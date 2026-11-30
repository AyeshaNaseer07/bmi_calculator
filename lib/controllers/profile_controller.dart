import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../core/utils/photo_permission.dart';
import '../data/models/user_profile_model.dart';
import '../data/services/storage_service.dart';
import '../data/services/analytics_service.dart';

class ProfileController extends GetxController {
  final StorageService _storage = Get.find<StorageService>();
  final ImagePicker _picker = ImagePicker();
  final Rx<UserProfile> userProfile = const UserProfile().obs;
  final RxnString profileImagePath = RxnString();
  /// True while a picked photo is being saved ("Uploading photo...").
  final RxBool isUploading = false.obs;

  /// Picker open or photo saving: ignores repeat taps.
  bool _busy = false;

  @override
  void onInit() {
    super.onInit();
    loadProfile();
  }

  void loadProfile() {
    userProfile.value = _storage.getUserProfile();
    profileImagePath.value = _storage.getProfileImagePath();
  }

  Future<void> updateName(String newName) async {
    final current = userProfile.value;
    final updated = current.copyWith(name: newName.trim());
    userProfile.value = updated;
    await _storage.saveUserProfile(updated);
  }

  Future<void> pickProfileImage() async {
    if (_busy) return;
    _busy = true;
    try {
      if (!await PhotoPermission.request()) return;
      // Opens straight away; no overlay while the picker is up.
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (picked == null) return;

      isUploading.value = true;
      await Future.wait([
        _storage.setProfileImagePath(picked.path),
        Future.delayed(const Duration(milliseconds: 900)),
      ]);
      profileImagePath.value = picked.path;
      AnalyticsService.log(AnalyticsService.profilePhotoUpdated);
    } finally {
      isUploading.value = false;
      _busy = false;
    }
  }
}
