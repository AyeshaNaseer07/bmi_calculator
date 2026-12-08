import 'package:get/get.dart';

import '../data/models/bmi_record_model.dart';
import '../data/models/user_profile_model.dart';
import '../data/services/bmi_service.dart';
import '../data/services/storage_service.dart';
import 'profile_controller.dart';
import '../data/services/analytics_service.dart';

class BMIController extends GetxController {
  static const int minAge = 1;
  static const int maxAge = 120;

  /// Allowed height: 119–221 cm, i.e. 3 ft 11 in – 7 ft 3 in.
  static const double minHeightCm = 119.0;
  static const double maxHeightCm = 221.0;

  /// Allowed weight: 30–130 kg, i.e. 66.1–286.6 lb.
  static const double minWeightKg = 30.0;
  static const double maxWeightKg = 130.0;

  final StorageService _storage = Get.find<StorageService>();

  final Rx<Gender> selectedGender = Gender.male.obs;
  final RxInt age = 0.obs;
  final Rx<ActivityLevel> activity = ActivityLevel.lightlyActive.obs;
  final RxDouble heightCm = 0.0.obs;
  final RxDouble weightKg = 0.0.obs;

  bool get hasAge => age.value > 0;
  bool get hasHeight => heightCm.value > 0;
  bool get hasWeight => weightKg.value > 0;
  bool get canCalculate => hasAge && hasHeight && hasWeight;

  final RxBool isCm = true.obs;
  final RxBool isKg = true.obs;

  final RxList<BMIRecord> bmiHistory = <BMIRecord>[].obs;
  final Rxn<BMIRecord> latestRecord = Rxn<BMIRecord>();

  @override
  void onInit() {
    super.onInit();
    loadHistory();
  }

  void loadHistory() {
    final list = _storage.getBmiHistory();
    bmiHistory.assignAll(list);
    if (list.isNotEmpty) {
      final latest = list.first;
      latestRecord.value = latest;
      activity.value = latest.activity;
      final g = latest.gender.trim().toLowerCase();
      if (g == 'female' || g == 'female'.tr.toLowerCase()) {
        selectedGender.value = Gender.female;
      } else if (g == 'male' || g == 'male'.tr.toLowerCase()) {
        selectedGender.value = Gender.male;
      }
      age.value = latest.age;
      heightCm.value = latest.heightCm;
      weightKg.value = latest.weightKg;
      isCm.value = latest.isCm;
      isKg.value = latest.isKg;
    } else if (_storage.hasUserProfile()) {
      final profile = _storage.getUserProfile();
      selectedGender.value = profile.gender;
      if (profile.activityLevel != null) {
        activity.value = profile.activityLevel!;
      }
      if (profile.age > 0) {
        age.value = profile.age;
      }
      if (profile.heightCm > 0) {
        heightCm.value = profile.heightCm;
      }
      if (profile.weightKg > 0) {
        weightKg.value = profile.weightKg;
      }
    }
  }

  double get calculatedBMI {
    return BMIService.calculateBMI(
      weightKg: weightKg.value,
      heightCm: heightCm.value,
    );
  }

  BMICategory get calculatedCategory {
    return BMIService.getCategory(calculatedBMI);
  }

  void setGender(Gender gender) {
    selectedGender.value = gender;
  }

  void setActivity(ActivityLevel level) {
    activity.value = level;
  }

  void setAge(int newAge) {
    age.value = newAge.clamp(minAge, maxAge);
  }

  void setHeight(double cm) {
    heightCm.value = double.parse(cm.toStringAsFixed(1));
  }

  void setWeight(double kg) {
    weightKg.value = double.parse(kg.toStringAsFixed(1));
  }

  void setHeightFromInput(double cm) {
    setHeight(cm.clamp(minHeightCm, maxHeightCm));
  }

  void setWeightFromInput(double kg) {
    setWeight(kg.clamp(minWeightKg, maxWeightKg));
  }

  void toggleHeightUnit(bool useCm) {
    isCm.value = useCm;
  }

  void toggleWeightUnit(bool useKg) {
    isKg.value = useKg;
  }

  void resetInputs() {
    selectedGender.value = Gender.male;
    age.value = 0;
    activity.value = ActivityLevel.lightlyActive;
    heightCm.value = 0.0;
    weightKg.value = 0.0;
    isCm.value = true;
    isKg.value = true;
  }

  Future<BMIRecord> calculateAndSave() async {
    final bmi = calculatedBMI;
    final category = calculatedCategory;
    final record = BMIRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      bmiValue: bmi,
      weightKg: weightKg.value,
      heightCm: heightCm.value,
      age: age.value,
      gender: selectedGender.value.name,
      category: category,
      date: DateTime.now(),
      isCm: isCm.value,
      isKg: isKg.value,
      activity: activity.value,
    );

    await _storage.addBmiRecord(record);
    bmiHistory.insert(0, record);
    latestRecord.value = record;
    AnalyticsService.log(AnalyticsService.bmiCalculated, {
      'category': category.name,
      'gender': record.gender,
      'activity': record.activity.name,
    });

    final profile = _storage.getUserProfile();
    final updatedProfile = profile.copyWith(
      gender: selectedGender.value,
      age: age.value,
      heightCm: heightCm.value,
      weightKg: weightKg.value,
    );
    await _storage.saveUserProfile(updatedProfile);
    if (Get.isRegistered<ProfileController>()) {
      Get.find<ProfileController>().userProfile.value = updatedProfile;
    }

    return record;
  }

  void deleteRecord(String id) async {
    AnalyticsService.log(AnalyticsService.recordsDeleted, {'count': 1});
    bmiHistory.removeWhere((item) => item.id == id);
    await _storage.saveBmiHistory(bmiHistory);
    if (latestRecord.value?.id == id) {
      latestRecord.value = bmiHistory.isNotEmpty ? bmiHistory.first : null;
    }
  }

  void deleteMultipleRecords(Iterable<String> ids) async {
    final idSet = ids.toSet();
    AnalyticsService.log(AnalyticsService.recordsDeleted, {
      'count': idSet.length,
    });
    bmiHistory.removeWhere((item) => idSet.contains(item.id));
    await _storage.saveBmiHistory(bmiHistory);
    if (idSet.contains(latestRecord.value?.id)) {
      latestRecord.value = bmiHistory.isNotEmpty ? bmiHistory.first : null;
    }
  }
}
