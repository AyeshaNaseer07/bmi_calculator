import 'package:get/get.dart';

import '../models/bmi_record_model.dart';
import '../models/user_profile_model.dart' show ActivityLevel, HealthGoal;

extension ActivityLevelFactor on ActivityLevel {
  double get factor {
    switch (this) {
      case ActivityLevel.sedentary:
        return 1.2;
      case ActivityLevel.lightlyActive:
        return 1.375;
      case ActivityLevel.moderatelyActive:
        return 1.55;
      case ActivityLevel.veryActive:
        return 1.725;
      case ActivityLevel.extraActive:
        return 1.9;
    }
  }
}

class CalorieTarget {
  final int kcal;
  final int maintenance;
  final String goal;
  final bool needsCare;

  const CalorieTarget({
    required this.kcal,
    required this.maintenance,
    required this.goal,
    required this.needsCare,
  });
}

class CalorieService {
  CalorieService._();

  static const int _minFemale = 1200;
  static const int _minMale = 1500;

  static CalorieTarget forRecord(BMIRecord r, {HealthGoal? goal}) {
    final g = r.gender.trim().toLowerCase();
    final genderOffset = g == 'male' ? 5.0 : (g == 'female' ? -161.0 : -78.0);
    final bmr = 10 * r.weightKg + 6.25 * r.heightCm - 5 * r.age + genderOffset;
    final maintenance = bmr * r.activity.factor;

    final minimum = g == 'male' ? _minMale : _minFemale;
    final isMinor = r.age < 18;

    double adjust;
    String goalText;
    switch (r.category) {
      case BMICategory.underweight:
        adjust = isMinor ? 0 : 400;
        goalText = isMinor
            ? 'support_healthy_growth'.tr
            : 'gain_weight_gradually'.tr;
        break;
      case BMICategory.normal:
        (adjust, goalText) = switch (goal) {
          _ when isMinor => (0.0, 'support_healthy_growth'.tr),
          HealthGoal.loseWeight => (-300.0, 'lose_weight_gradually'.tr),
          HealthGoal.buildMuscle => (250.0, 'build_muscle'.tr),
          _ => (0.0, 'maintain_your_weight'.tr),
        };
        break;
      case BMICategory.overweight:
      case BMICategory.obese:
        final deficit = r.category == BMICategory.obese ? -500.0 : -400.0;
        (adjust, goalText) = switch (goal) {
          _ when isMinor => (0.0, 'support_healthy_growth'.tr),
          HealthGoal.maintainWeight => (0.0, 'maintain_your_weight'.tr),
          // Lose fat slowly while building muscle on plenty of protein.
          HealthGoal.buildMuscle => (-200.0, 'build_muscle'.tr),
          _ => (deficit, 'lose_weight_gradually'.tr),
        };
        break;
    }

    var target = maintenance + adjust;
    // Never below the safe minimum, and a deficit never turns into a surplus.
    if (adjust < 0 && target < minimum) {
      target = minimum < maintenance ? minimum.toDouble() : maintenance;
    }

    return CalorieTarget(
      kcal: _round50(target),
      maintenance: _round50(maintenance),
      goal: goalText,
      needsCare: isMinor,
    );
  }

  static int _round50(double v) => (v / 50).round() * 50;
}
