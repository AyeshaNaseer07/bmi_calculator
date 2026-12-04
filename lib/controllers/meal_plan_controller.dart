import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../data/models/ai_meal_plan_model.dart';
import '../data/models/user_profile_model.dart' show ActivityLevel, HealthGoal;
import '../data/models/bmi_record_model.dart';
import '../data/services/calorie_service.dart';
import '../data/services/gemini_meal_plan_generator.dart';
import '../data/services/localization_service.dart';
import '../data/services/meal_image_finder.dart';
import '../data/services/meal_plan_generator.dart';
import '../data/services/meal_plan_rules.dart';
import '../data/services/remote_config_service.dart';
import '../data/services/storage_service.dart';
import '../views/insights/meal_plan_data.dart';

class MealPlanController extends GetxController {
  static MealPlanController get to => Get.isRegistered<MealPlanController>()
      ? Get.find<MealPlanController>()
      : Get.put(MealPlanController(), permanent: true);

  final StorageService _storage = Get.find<StorageService>();

  /// Weeks one weekly / one monthly purchase unlocks.
  static const int weeklyWeeks = 1;
  static const int monthlyWeeks = 4;

  final RxSet<String> eaten = <String>{}.obs;

  /// Weeks bought so far. They unlock in order: Week 1, then 2, and so on.
  final RxInt purchasedWeeks = 0.obs;

  BMICategory category = BMICategory.normal;

  int targetKcal = 0;
  String goal = '';
  bool needsCare = false;
  ActivityLevel activity = ActivityLevel.lightlyActive;
  int age = 25;
  double weightKg = 70;

  // ── AI (Gemini) plan ──
  final Rxn<AiMealPlan> aiPlan = Rxn<AiMealPlan>();
  final RxSet<String> _loading = <String>{}.obs;
  final RxSet<String> _failed = <String>{}.obs;
  final RxSet<String> _unsafe = <String>{}.obs;

  /// Saved weeks whose photos are still being looked up (`planId_week`).
  final RxSet<String> _photoPending = <String>{}.obs;
  final RxBool aiFailed = false.obs;

  MealPlanRequest? _request;
  GeminiMealPlanGenerator? _generator;
  Future<void> _queue = Future.value();

  /// Saved weeks queued for translation (`planId_week`).
  final Set<String> _translating = {};
  final RxSet<String> _translationFailed = <String>{}.obs;

  /// True while saved weeks are being put into the language now selected.
  bool get isTranslatingPlan {
    final plan = aiPlan.value;
    if (plan == null) return false;
    final language = _languageName();
    return plan.weeks.keys.any((week) {
      final tag = '${plan.id}_$week';
      return plan.languageOf(week) != language &&
          !_translationFailed.contains(tag) &&
          !_failed.contains(tag);
    });
  }

  bool _fillingPhotos = false;

  @override
  void onInit() {
    super.onInit();
    final saved = _storage.getEatenMeals();
    if (saved.isNotEmpty) eaten.addAll(saved);
    purchasedWeeks.value = _storage.getUnlockedMealWeeks();
    // Back on the 7-day plan: don't leave a day past its end selected.
    ever<AiMealPlan?>(aiPlan, (_) {
      if (selectedDay.value > totalDays) selectedDay.value = 1;
    });
  }

  void useRecord(BMIRecord r, {HealthGoal? healthGoal}) {
    category = r.category;
    activity = r.activity;
    age = r.age;
    weightKg = r.weightKg;
    final t = CalorieService.forRecord(r, goal: healthGoal);
    targetKcal = t.kcal;
    goal = t.goal;
    needsCare = t.needsCare;
  }

  void usePlanRequest(MealPlanRequest request) {
    final remote = Get.isRegistered<RemoteConfigService>()
        ? RemoteConfigService.to
        : null;
    if (remote == null || !remote.isGeminiMealPlanEnabled) {
      aiPlan.value = null;
      return;
    }
    if (_generator?.apiKey != remote.geminiApiKey ||
        !listEquals(_generator?.models, remote.geminiModels)) {
      _generator = GeminiMealPlanGenerator(
        apiKey: remote.geminiApiKey,
        models: remote.geminiModels,
      );
    }
    aiFailed.value = false;
    _translationFailed.clear();

    final current = aiPlan.value ?? _storage.getAiMealPlan();
    if (current != null && request.matches(current.signature)) {
      if (current.targetKcal > 0) {
        request = request.copyWith(targetKcal: current.targetKcal);
        targetKcal = current.targetKcal;
      }
      _request = request;
      if (aiPlan.value?.id != current.id) {
        aiPlan.value = current;
        selectedDay.value = currentDay;
      }
      _findUnsafeWeeks(current);
    } else {
      _request = request;
      aiPlan.value = AiMealPlan(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        signature: request.signature,
        createdAt: DateTime.now(),
        totalWeeks: request.totalWeeks,
        slots: request.slots,
        targetKcal: request.targetKcal,
        language: _languageName(),
      );
      selectedDay.value = 1;
    }
    _ensureAhead();
    _queuePhotoFill();
  }

  void _findUnsafeWeeks(AiMealPlan plan) {
    final base = _request;
    if (base == null) return;
    for (final e in plan.weeks.entries) {
      final language = _weekLanguage(plan, e.key);
      final rules = MealPlanRules(base.copyWith(language: language));
      final english = language == 'English';
      final week = [
        for (final d in e.value)
          [for (final m in d) CheckedMeal.of(m, english: english)],
      ];
      final problems = rules.unsafeProblems(week);
      if (problems.isEmpty) continue;
      debugPrint(
        '[MealPlan] saved week ${e.key} breaks a safety rule: '
        '${problems.first}',
      );
      _unsafe.add('${plan.id}_${e.key}');
      ensureWeek(e.key);
    }
  }

  String _weekLanguage(AiMealPlan plan, int week) {
    final language = plan.languageOf(week);
    return language.isNotEmpty ? language : _languageName();
  }

  /// Answers the current AI plan is being made with (for the loading copy).
  MealPlanRequest? get planRequest => _request;

  bool isWeekUnlocked(int week) => week >= 1 && week <= purchasedWeeks.value;

  /// Weeks of this plan the user can open.
  int get unlockedWeeks => purchasedWeeks.value.clamp(0, totalWeeks).toInt();

  /// Days of this plan the user can open.
  int get unlockedDays => (unlockedWeeks * 7).clamp(0, totalDays).toInt();

  void unlockWeeks(int count) {
    purchasedWeeks.value = (purchasedWeeks.value + count).clamp(0, 520).toInt();
    _storage.setUnlockedMealWeeks(purchasedWeeks.value);
    _ensureAhead();
  }

  bool get isAiPlan => aiPlan.value != null;
  int get totalDays => aiPlan.value?.totalDays ?? MealPlanData.days;
  int get totalWeeks => aiPlan.value?.totalWeeks ?? 1;

  /// Meal slots of each day: the AI plan's, or the built-in three.
  List<String> get slots => aiPlan.value?.slots ?? AiMealPlan.standardSlots;

  /// Meals in one plan day (2–5 for an AI plan, 3 for the built-in plan).
  int get mealsPerDay => slots.length;

  /// Prefix of every meal key in the active plan.
  String get keyPrefix {
    final plan = aiPlan.value;
    return plan == null ? category.name : 'ai_${plan.id}';
  }

  /// Meals for a plan day, or null while that AI week is not ready.
  List<MealInfo>? mealsFor(int day) {
    final plan = aiPlan.value;
    if (plan == null) {
      return MealPlanData.mealsFor(category, day, targetKcal: targetKcal);
    }
    // A saved week with an unsafe meal stays hidden until it's fixed.
    if (_unsafe.contains('${plan.id}_${AiMealPlan.weekOfDay(day)}')) {
      return null;
    }
    final meals = plan.mealsForDay(day);
    if (meals == null || meals.length < plan.slots.length) return null;
    final lookingUp = _photoPending.contains(
      '${plan.id}_${AiMealPlan.weekOfDay(day)}',
    );
    return MealPlanData.aiMealsFor(
      category,
      keyPrefix,
      day,
      meals,
      slots: plan.slots,
      targetKcal: plan.targetKcal > 0 ? plan.targetKcal : targetKcal,
      mealTiming: _request?.mealTiming ?? '',
      photoPending: [
        for (final m in meals) lookingUp && MealImageFinder.needsPhoto(m),
      ],
    );
  }

  bool isWeekLoading(int week) {
    final plan = aiPlan.value;
    return plan != null && _loading.contains('${plan.id}_$week');
  }

  bool isWeekFailed(int week) {
    final plan = aiPlan.value;
    return plan != null && _failed.contains('${plan.id}_$week');
  }

  void selectWeek(int week) {
    selectedDay.value = (week - 1) * 7 + 1;
    ensureWeek(week);
  }

  Future<void> ensureWeek(int week) {
    final plan = aiPlan.value;
    final base = _request;
    final generator = _generator;
    if (plan == null || base == null || generator == null) {
      return Future.value();
    }
    final tag = '${plan.id}_$week';
    final fix = _unsafe.contains(tag);
    if (week < 1 ||
        week > plan.totalWeeks ||
        !isWeekUnlocked(week) ||
        _loading.contains(tag)) {
      return Future.value();
    }
    if (plan.hasWeek(week) && !fix) {
      return _ensureLanguage(plan, week, base, generator, tag);
    }
    _loading.add(tag);
    _failed.remove(tag);
    final next = _queue.then(
      (_) => fix
          ? _fixUnsafe(plan, week, base, generator, tag)
          : _generate(plan, week, base, generator, tag),
    );
    _queue = next.catchError((_) {});
    return next;
  }

  Future<void> _ensureLanguage(
    AiMealPlan plan,
    int week,
    MealPlanRequest base,
    MealPlanGenerator generator,
    String tag,
  ) {
    if (plan.languageOf(week) == _languageName() ||
        _translationFailed.contains(tag) ||
        !_translating.add(tag)) {
      return Future.value();
    }
    final next = _queue.then(
      (_) => _translate(plan, week, base, generator, tag),
    );
    _queue = next.catchError((_) {});
    return next;
  }

  Future<void> _translate(
    AiMealPlan plan,
    int week,
    MealPlanRequest base,
    MealPlanGenerator generator,
    String tag,
  ) async {
    try {
      final saved = plan.weeks[week];
      final from = plan.languageOf(week);
      final language = _languageName();
      if (aiPlan.value?.id != plan.id || saved == null || from == language) {
        return;
      }
      final translated = await generator.translateWeek(
        base.copyWith(week: week, language: language),
        saved,
        from: from,
      );
      final latest = plan.weeks[week];
      if (aiPlan.value?.id != plan.id) return;
      if (latest == null || !_sameDishes(latest, saved)) {
        // Dishes were replaced meanwhile: this translation no longer fits.
        _translationFailed.add(tag);
        return;
      }
      plan.weeks[week] = [
        for (int d = 0; d < latest.length; d++)
          [
            for (int s = 0; s < latest[d].length; s++)
              latest[d][s].withTextOf(translated[d][s]),
          ],
      ];
      plan.weekLanguages[week] = language;
      await _storage.saveAiMealPlan(plan);
      aiPlan.refresh();
    } catch (e) {
      debugPrint('[MealPlan] translating week $week failed: $e');
      _translationFailed.add(tag);
    } finally {
      _translating.remove(tag);
    }
  }

  static bool _sameDishes(List<List<AiMeal>> a, List<List<AiMeal>> b) =>
      listEquals(
        [for (final d in a) ...d.map((m) => m.name)],
        [for (final d in b) ...d.map((m) => m.name)],
      );

  Future<void> _generate(
    AiMealPlan plan,
    int week,
    MealPlanRequest base,
    MealPlanGenerator generator,
    String tag,
  ) async {
    try {
      if (aiPlan.value?.id != plan.id) return;
      final language = _languageName();
      final days = await generator.generateWeek(
        base.copyWith(
          week: week,
          totalWeeks: plan.totalWeeks,
          avoidNames: plan.usedNames(),
          language: language,
        ),
      );
      // A new plan may have started while this week was generating.
      if (aiPlan.value?.id != plan.id) return;
      plan.weeks[week] = days;
      plan.weekLanguages[week] = language;
      _queuePhotoFill([week]);
      await _storage.saveAiMealPlan(plan);
      aiPlan.refresh();
    } catch (e) {
      debugPrint('[MealPlan] week $week failed: $e');
      if (aiPlan.value?.id != plan.id) return;
      if (plan.weeks.isEmpty) {
        // Nothing generated yet: show the built-in plan instead.
        aiPlan.value = null;
        aiFailed.value = true;
      } else {
        _failed.add(tag);
      }
    } finally {
      _loading.remove(tag);
    }
  }

  Future<void> _fixUnsafe(
    AiMealPlan plan,
    int week,
    MealPlanRequest base,
    MealPlanGenerator generator,
    String tag,
  ) async {
    try {
      final saved = plan.weeks[week];
      if (aiPlan.value?.id != plan.id || saved == null) return;
      final language = _weekLanguage(plan, week);
      final fixed = await generator.replaceUnsafeMeals(
        base.copyWith(
          week: week,
          totalWeeks: plan.totalWeeks,
          avoidNames: plan.usedNames(exceptWeek: week),
          language: language,
        ),
        saved,
      );
      if (aiPlan.value?.id != plan.id) return;
      plan.weeks[week] = fixed;
      plan.weekLanguages[week] = language;
      _unsafe.remove(tag);
      _queuePhotoFill([week]);
      await _storage.saveAiMealPlan(plan);
      aiPlan.refresh();
      _ensureLanguage(plan, week, base, generator, tag);
    } catch (e) {
      debugPrint('[MealPlan] fixing week $week failed: $e');
      // Still hidden; the week shows a retry card.
      if (aiPlan.value?.id == plan.id) _failed.add(tag);
    } finally {
      _loading.remove(tag);
    }
  }

  void _queuePhotoFill([Iterable<int>? weeks]) {
    final plan = aiPlan.value;
    if (plan == null || _generator == null) return;
    for (final week in weeks ?? plan.weeks.keys) {
      final tag = '${plan.id}_$week';
      final saved = plan.weeks[week];
      // An unsafe week gets photos when its meals are replaced.
      if (saved != null &&
          !_unsafe.contains(tag) &&
          saved.any(
            (d) =>
                d.any((m) => m.photo.isEmpty || MealImageFinder.needsPhoto(m)),
          )) {
        _photoPending.add(tag);
      }
    }
    if (!_fillingPhotos) _fillPhotos();
  }

  Future<void> _fillPhotos() async {
    _fillingPhotos = true;
    while (_photoPending.isNotEmpty) {
      final onScreen = '${aiPlan.value?.id}_$selectedWeek';
      final tag = _photoPending.contains(onScreen)
          ? onScreen
          : _photoPending.first;
      var done = true;
      try {
        done = await _fillWeek(tag);
      } catch (e) {
        debugPrint('[MealPlan] photo fill failed: $e');
      }
      if (done) _photoPending.remove(tag);
    }
    _fillingPhotos = false;
  }

  /// False when the week changed during the lookup, so it must run again.
  Future<bool> _fillWeek(String tag) async {
    final plan = aiPlan.value;
    final base = _request;
    final generator = _generator;
    if (plan == null || base == null || generator == null) return true;
    final week = int.parse(tag.split('_').last);
    final saved = plan.weeks[week];
    // [tag] may belong to a plan that has since been replaced.
    if (tag != '${plan.id}_$week' || saved == null) return true;
    final filled = await generator.fillMissingPhotos(
      base.copyWith(week: week, language: _weekLanguage(plan, week)),
      saved,
    );
    // Don't overwrite a week that changed during the lookup.
    if (aiPlan.value?.id != plan.id) return true;
    if (!identical(plan.weeks[week], saved)) return false;
    plan.weeks[week] = filled;
    await _storage.saveAiMealPlan(plan);
    aiPlan.refresh();
    return true;
  }

  /// Retries after the first week failed and the built-in plan took over.
  void retryAiPlan() {
    final r = _request;
    if (r != null) usePlanRequest(r);
  }

  /// Keeps the current week and the one after it ready.
  void _ensureAhead() {
    final plan = aiPlan.value;
    if (plan == null) return;
    final week = AiMealPlan.weekOfDay(currentDay);
    ensureWeek(week);
    ensureWeek(AiMealPlan.weekOfDay(selectedDay.value));
    ensureWeek(week + 1);
    // Every saved week, so none stays in the previous language.
    for (final saved in plan.weeks.keys.toList()..sort()) {
      ensureWeek(saved);
    }
  }

  /// The saved app language, as the English name the prompt uses.
  String _languageName() {
    final code = _storage.getLanguage();
    return LocalizationService.supportedLanguages
            .firstWhereOrNull((l) => l.code == code)
            ?.englishName ??
        'English';
  }

  // ── Progress ──
  final RxInt selectedDay = 1.obs;

  int get selectedWeek => AiMealPlan.weekOfDay(selectedDay.value);

  bool isEaten(String key) => eaten.contains(key);

  void markEaten(String key) {
    eaten.add(key);
    _storage.saveEatenMeals(eaten.toSet());
    _ensureAhead();
  }

  int eatenOnDay(int day) {
    final prefix = '${keyPrefix}_d${day}_';
    return eaten.where((k) => k.startsWith(prefix)).length;
  }

  int get eatenInPlan {
    final prefix = '${keyPrefix}_d';
    return eaten.where((k) => k.startsWith(prefix)).length;
  }

  int get daysCompleted =>
      [for (int d = 1; d <= unlockedDays; d++) eatenOnDay(d)]
          .where((n) => n >= mealsPerDay)
          .length;

  int get streak {
    int s = 0;
    for (int d = 1; d <= unlockedDays; d++) {
      if (eatenOnDay(d) >= mealsPerDay) {
        s++;
      } else {
        break;
      }
    }
    return s;
  }

  int get currentDay {
    for (int d = 1; d <= unlockedDays; d++) {
      if (eatenOnDay(d) < mealsPerDay) return d;
    }
    return unlockedDays < 1 ? 1 : unlockedDays;
  }
}
