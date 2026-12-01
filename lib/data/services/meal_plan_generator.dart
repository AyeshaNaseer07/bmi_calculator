import '../models/ai_meal_plan_model.dart';

abstract class MealSlots {
  static const List<String> standard = ['breakfast', 'lunch', 'dinner'];
  static List<String> of(String mealsPerDay, {String mealTiming = ''}) =>
      switch (mealsPerDay) {
        '2' when mealTiming == 'late' => const ['lunch', 'dinner'],
        '2' => const ['breakfast', 'dinner'],
        '4' => const ['breakfast', 'lunch', 'snack', 'dinner'],
        '5_plus' => const [
          'breakfast',
          'morning_snack',
          'lunch',
          'afternoon_snack',
          'dinner',
        ],
        _ => standard,
      };

  static bool isSnack(String slot) => slot.endsWith('snack');
  static (String, String) timeOf(String slot, String mealTiming) {
    final times = switch (mealTiming) {
      'early' => _earlyTimes,
      'late' => _lateTimes,
      _ => _regularTimes,
    };
    return times[slot] ?? times['lunch']!;
  }

  static const _regularTimes = {
    'breakfast': ('8:00', 'am'),
    'morning_snack': ('10:30', 'am'),
    'lunch': ('1:00', 'pm'),
    'snack': ('4:00', 'pm'),
    'afternoon_snack': ('4:00', 'pm'),
    'dinner': ('7:00', 'pm'),
  };

  /// "Early meals (breakfast by 8 AM)".
  static const _earlyTimes = {
    'breakfast': ('7:00', 'am'),
    'morning_snack': ('10:00', 'am'),
    'lunch': ('12:30', 'pm'),
    'snack': ('3:30', 'pm'),
    'afternoon_snack': ('3:30', 'pm'),
    'dinner': ('6:30', 'pm'),
  };

  /// "Late meals (after 9 PM)".
  static const _lateTimes = {
    'breakfast': ('9:30', 'am'),
    'morning_snack': ('12:00', 'pm'),
    'lunch': ('2:00', 'pm'),
    'snack': ('5:30', 'pm'),
    'afternoon_snack': ('5:30', 'pm'),
    'dinner': ('9:30', 'pm'),
  };
}

class MealPlanRequest {
  final int week;
  final int totalWeeks;
  final int targetKcal;
  final String bmiCategory;
  final int age;
  final String gender;
  final double heightCm;
  final double weightKg;
  final String activity;
  final String healthGoal;
  final List<String> conditions;
  final List<String> allergies;
  final String dietType;
  final String cuisine;
  final List<String> dislikes;
  final String cooking;
  final String sleep;
  final String water;
  final String mealTiming;
  final String notes;
  final String mealsPerDay;
  final String language;
  final String region;
  final List<String> avoidNames;
  final List<String> photoKeys;

  const MealPlanRequest({
    required this.week,
    required this.totalWeeks,
    required this.targetKcal,
    required this.bmiCategory,
    required this.age,
    required this.gender,
    required this.heightCm,
    required this.weightKg,
    required this.activity,
    required this.healthGoal,
    required this.conditions,
    required this.allergies,
    required this.dietType,
    required this.cuisine,
    required this.dislikes,
    required this.cooking,
    required this.sleep,
    required this.water,
    required this.mealTiming,
    required this.notes,
    this.mealsPerDay = '',
    required this.language,
    this.region = '',
    required this.avoidNames,
    required this.photoKeys,
  });

  MealPlanRequest copyWith({
    int? week,
    int? totalWeeks,
    int? targetKcal,
    List<String>? avoidNames,
    String? language,
  }) => MealPlanRequest(
    week: week ?? this.week,
    totalWeeks: totalWeeks ?? this.totalWeeks,
    targetKcal: targetKcal ?? this.targetKcal,
    bmiCategory: bmiCategory,
    age: age,
    gender: gender,
    heightCm: heightCm,
    weightKg: weightKg,
    activity: activity,
    healthGoal: healthGoal,
    conditions: conditions,
    allergies: allergies,
    dietType: dietType,
    cuisine: cuisine,
    dislikes: dislikes,
    cooking: cooking,
    sleep: sleep,
    water: water,
    mealTiming: mealTiming,
    notes: notes,
    mealsPerDay: mealsPerDay,
    language: language ?? this.language,
    region: region,
    avoidNames: avoidNames ?? this.avoidNames,
    photoKeys: photoKeys,
  );

  List<String> get slots => MealSlots.of(mealsPerDay, mealTiming: mealTiming);

  String get signature => [
    age,
    gender,
    heightCm.toStringAsFixed(1),
    weightKg.toStringAsFixed(1),
    activity,
    healthGoal,
    (List.of(conditions)..sort()).join(','),
    (List.of(allergies)..sort()).join(','),
    dietType,
    cuisine,
    (List.of(dislikes)..sort()).join(','),
    cooking,
    '', // [_retiredSlot]
    sleep,
    water,
    mealTiming,
    notes.trim(),
    if (slots.length != 3) 'meals=${slots.join(',')}',
  ].join('|');

  /// Position in [signature] of the budget answer setup no longer asks for.
  static const int _retiredSlot = 12;

  bool matches(String saved) {
    final parts = saved.split('|');
    final skip = parts.first == 'v2' ? 3 : 2;
    return _sameAnswers(parts) ||
        (parts.length > skip && _sameAnswers(parts.sublist(skip)));
  }

  /// Plans saved with a budget answer still count as the same answers.
  bool _sameAnswers(List<String> saved) =>
      [for (int i = 0; i < saved.length; i++) i == _retiredSlot ? '' : saved[i]]
          .join('|') ==
      signature;
}

class MealPlanException implements Exception {
  final String message;
  final bool retryable;
  final int? statusCode;
  const MealPlanException(
    this.message, {
    this.retryable = true,
    this.statusCode,
  });

  @override
  String toString() => 'MealPlanException: $message';
}

abstract class MealPlanGenerator {
  Future<List<List<AiMeal>>> generateWeek(MealPlanRequest request);
  Future<List<List<AiMeal>>> replaceUnsafeMeals(
    MealPlanRequest request,
    List<List<AiMeal>> week,
  );

  Future<List<List<AiMeal>>> fillMissingPhotos(
    MealPlanRequest request,
    List<List<AiMeal>> week,
  );

  /// [week], written in [from], rewritten in the request's language. Dishes,
  /// amounts, nutrition and photos stay as they are.
  Future<List<List<AiMeal>>> translateWeek(
    MealPlanRequest request,
    List<List<AiMeal>> week, {
    required String from,
  });
}
