import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/models/ai_meal_plan_model.dart';
import '../../data/models/bmi_record_model.dart';
import '../../data/services/meal_image_finder.dart';
import '../../data/services/meal_plan_generator.dart' show MealSlots;
import 'meal_plan_normal.dart';
import 'meal_plan_obese.dart';
import 'meal_plan_overweight.dart';
import 'meal_plan_raw.dart';
import 'meal_plan_underweight.dart';

const Map<String, String> kMealPhotoOverrides = {};

const String _meals = 'assets/images/meals';
const String _fallbackPhoto = '$_meals/oatmeal_bowl.webp';
const String _badges = 'assets/images/badges';

/// Photo for each dish, by meal name (shared by all four BMI plans).
const Map<String, String> _mealPhotos = {
  'Peanut Butter Oats': '$_meals/peanut_butter_oats.webp',
  'Chicken & Rice Bowl': '$_meals/chicken_rice_bowl.webp',
  'Salmon, Quinoa & Avocado': '$_meals/salmon_quinoa_avocado.webp',
  'Cheese Omelette & Toast': '$_meals/cheese_omelette_toast.webp',
  'Beef & Sweet Potato Wrap': '$_meals/beef_sweet_potato_wrap.webp',
  'Creamy Chicken Pasta': '$_meals/creamy_chicken_pasta.webp',
  'Nutty Smoothie Bowl': '$_meals/smoothie_bowl.webp',
  'Tuna Pasta Salad': '$_meals/tuna_pasta.webp',
  'Lamb Curry with Rice': '$_meals/lamb_curry_rice.webp',
  'Avocado Egg Toast': '$_meals/egg_avocado_toast.webp',
  'Turkey Hummus Sandwich': '$_meals/turkey_sandwich.webp',
  'Beef & Noodle Stir-fry': '$_meals/beef_stir_fry_noodles.webp',
  'Granola Yogurt Parfait': '$_meals/granola_yogurt_parfait.webp',
  'Falafel Rice Plate': '$_meals/falafel_plate.webp',
  'Baked Cod & Potatoes': '$_meals/baked_cod.webp',
  'Banana Pancakes': '$_meals/banana_pancakes.webp',
  'Chicken Quesadilla': '$_meals/chicken_quesadilla.webp',
  'Lentil Veggie Stew': '$_meals/lentil_soup.webp',
  'Overnight Oats & Almonds': '$_meals/overnight_oats_jar.webp',
  'Egg Fried Rice Bowl': '$_meals/egg_fried_rice.webp',
  'Roast Chicken & Mash': '$_meals/roast_chicken_mashed_potato.webp',
  'Greek Yogurt Bowl': '$_meals/greek_yogurt_berries.webp',
  'Grilled Chicken Salad': '$_meals/grilled_chicken_salad.webp',
  'Salmon & Vegetables': '$_meals/salmon_vegetables.webp',
  'Veggie Scramble & Toast': '$_meals/veggie_scramble_toast.webp',
  'Quinoa Chickpea Bowl': '$_meals/quinoa_chickpea_bowl.webp',
  'Turkey Stir-fry & Rice': '$_meals/turkey_stir_fry.webp',
  'Oats with Berries': '$_meals/oatmeal_bowl.webp',
  'Tuna Whole-grain Wrap': '$_meals/tuna_wrap.webp',
  'Baked Cod & Veg': '$_meals/baked_cod.webp',
  'Lentil Veggie Soup': '$_meals/lentil_soup.webp',
  'Chicken Fajita Plate': '$_meals/chicken_fajita.webp',
  'Fruit & Cottage Cheese': '$_meals/cottage_cheese_fruit.webp',
  'Mediterranean Chicken Bowl': '$_meals/mediterranean_chicken_bowl.webp',
  'Shrimp Veggie Noodles': '$_meals/shrimp_noodles.webp',
  'Banana Oat Pancakes': '$_meals/banana_oat_pancakes.webp',
  'Hummus Veggie Sandwich': '$_meals/hummus_veggie_sandwich.webp',
  'Salmon & Quinoa': '$_meals/salmon_with_quinoa.webp',
  'Chia Pudding & Fruit': '$_meals/chia_pudding.webp',
  'Chicken Rice Bowl': '$_meals/chicken_rice_bowl.webp',
  'Veggie Lentil Curry': '$_meals/lentil_curry.webp',
  'Veggie Egg-White Omelette': '$_meals/veggie_omelette.webp',
  'Grilled Chicken & Greens': '$_meals/grilled_chicken_salad.webp',
  'Baked Fish & Veg': '$_meals/baked_cod.webp',
  'Berry Protein Smoothie': '$_meals/smoothie_bowl.webp',
  'Turkey Lettuce Wraps': '$_meals/turkey_lettuce_wraps.webp',
  'Zucchini Noodles & Chicken': '$_meals/zucchini_noodles.webp',
  'Light Overnight Oats': '$_meals/overnight_oats_jar.webp',
  'Chickpea Salad Bowl': '$_meals/chickpea_salad.webp',
  'Grilled Shrimp & Veg': '$_meals/grilled_shrimp.webp',
  'Greek Yogurt & Apple': '$_meals/greek_yogurt_berries.webp',
  'Herbed Chicken & Broccoli': '$_meals/chicken_broccoli.webp',
  'Mushroom Scramble': '$_meals/mushroom_scramble.webp',
  'Tuna Cucumber Bowl': '$_meals/tuna_salad.webp',
  'Baked Cod & Cauli Mash': '$_meals/baked_cod.webp',
  'Cottage Cheese & Berries': '$_meals/cottage_cheese_fruit.webp',
  'Chicken Veggie Soup': '$_meals/chicken_soup.webp',
  'Turkey Meatballs & Salad': '$_meals/turkey_meatballs.webp',
  'Chia Oat Bowl': '$_meals/chia_pudding.webp',
  'Grilled Veggie Wrap': '$_meals/grilled_veggie_wrap.webp',
  'Steamed Fish & Greens': '$_meals/steamed_fish_greens.webp',
  'Spinach Egg-White Wrap': '$_meals/egg_white_wrap.webp',
  'Yogurt & Berries': '$_meals/greek_yogurt_berries.webp',
  'Veggie Lentil Soup': '$_meals/lentil_soup.webp',
  'Lemon Herb Chicken': '$_meals/lemon_herb_chicken.webp',
  'Veggie Omelette': '$_meals/veggie_omelette.webp',
  'Cucumber Tuna Bowl': '$_meals/tuna_salad.webp',
  'Baked Cod & Zucchini': '$_meals/baked_cod.webp',
  'Chickpea Veggie Bowl': '$_meals/chickpea_salad.webp',
  'Grilled Shrimp Salad': '$_meals/grilled_shrimp.webp',
  'Protein Smoothie': '$_meals/smoothie_bowl.webp',
  'Turkey Veggie Wrap': '$_meals/turkey_lettuce_wraps.webp',
  'Chicken & Broccoli': '$_meals/chicken_broccoli.webp',
  'Cottage Cheese & Fruit': '$_meals/cottage_cheese_fruit.webp',
  'Baked Fish & Cauliflower': '$_meals/baked_cod.webp',
  'Chia Berry Cup': '$_meals/chia_pudding.webp',
  'Grilled Veggie Bowl': '$_meals/grilled_veggie_wrap.webp',
  'Herbed Turkey & Salad': '$_meals/turkey_meatballs.webp',
};

/// Badge icon for a dish, from the first of [texts] (English dish name,
/// photo file name…) that names a known kind of food.
String _badgeFor(List<String> texts) {
  for (final text in texts) {
    final words = {
      for (final w in text.toLowerCase().split(RegExp(r'[^a-z]+')))
        if (w.isNotEmpty)
          w.length > 3 && w.endsWith('s') ? w.substring(0, w.length - 1) : w,
    };
    for (final (badge, keys) in _badgeWords) {
      if (keys.any(words.contains)) return '$_badges/$badge.webp';
    }
  }
  return '$_badges/salad.webp';
}

/// Checked in order: the kind of dish (soup, curry, wrap) before its
/// protein, and the protein before sides such as raita or salad.
const _badgeWords = [
  ('shrimp', {'shrimp', 'prawn', 'jhinga'}),
  (
    'salmon',
    {
      'salmon',
      'cod',
      'tuna',
      'fish',
      'tilapia',
      'trout',
      'sardine',
      'mackerel',
      'machli',
      'pomfret',
      'rohu',
    },
  ),
  ('soup', {'soup', 'stew', 'shorba', 'yakhni', 'broth', 'haleem', 'chowder'}),
  (
    'curry',
    {
      'curry',
      'karahi',
      'kadai',
      'qeema',
      'keema',
      'daal',
      'dal',
      'dhal',
      'lentil',
      'chana',
      'chole',
      'sabzi',
      'korma',
      'handi',
      'nihari',
      'saag',
      'palak',
      'masala',
      'bhuna',
      'jalfrezi',
      'aloo',
      'biryani',
      'pulao',
    },
  ),
  (
    'wrap',
    {
      'wrap',
      'sandwich',
      'quesadilla',
      'fajita',
      'roll',
      'burrito',
      'taco',
      'shawarma',
    },
  ),
  ('pancake', {'pancake', 'cheela', 'chilla', 'crepe', 'waffle', 'dosa'}),
  ('smoothie', {'smoothie', 'shake', 'lassi'}),
  (
    'oats',
    {
      'oat',
      'oatmeal',
      'porridge',
      'daliya',
      'dalia',
      'granola',
      'muesli',
      'chia',
    },
  ),
  (
    'egg',
    {
      'egg',
      'omelette',
      'omelet',
      'scramble',
      'scrambled',
      'frittata',
      'shakshuka',
      'anda',
    },
  ),
  ('chicken', {'chicken', 'tikka', 'tandoori', 'turkey'}),
  // No red-meat badge: a cooked dish reads better than a chicken.
  (
    'curry',
    {
      'beef',
      'mutton',
      'lamb',
      'goat',
      'kebab',
      'kabab',
      'kofta',
      'meatball',
      'steak',
    },
  ),
  (
    'yogurt',
    {'yogurt', 'yoghurt', 'dahi', 'raita', 'parfait', 'cottage', 'curd'},
  ),
  ('avocado', {'avocado'}),
  (
    'salad',
    {
      'salad',
      'chickpea',
      'quinoa',
      'falafel',
      'zucchini',
      'bowl',
      'kachumber',
      'hummus',
      'veggie',
      'vegetable',
    },
  ),
];

const _slots = ['breakfast', 'lunch', 'dinner'];
const _slotPrepMinutes = {
  'breakfast': 10,
  'morning_snack': 5,
  'lunch': 15,
  'snack': 5,
  'afternoon_snack': 5,
  'dinner': 25,
};

class MealInfo {
  final String key;
  final BMICategory category;
  final int day;
  final String slotKey;
  final String name;
  final String blurb;
  final int kcal;
  final String photo;

  /// Network photo from a public site (AI plans), or empty. [photo] is shown
  /// while it loads or if it fails.
  final String imageUrl;
  final String badge;
  final String tag;
  final IconData tagIcon;
  final String time;
  final String prep;
  final List<String> chips;
  final int protein, carbs, fat;
  final int target;
  final List<List<String>> ingredients;
  final String note;

  /// How much the base portion was scaled to fit the user's calorie target.
  final double portion;

  const MealInfo({
    required this.key,
    required this.category,
    required this.day,
    required this.slotKey,
    required this.name,
    required this.blurb,
    required this.kcal,
    required this.photo,
    this.imageUrl = '',
    required this.badge,
    required this.tag,
    required this.tagIcon,
    required this.time,
    required this.prep,
    required this.chips,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.target,
    required this.ingredients,
    required this.note,
    this.portion = 1.0,
  });

  /// e.g. `Portion ×1.3`, empty when the base portion is used.
  String get portionLabel => (portion - 1).abs() < 0.04
      ? ''
      : 'portion_x'.trParams({'value': portion.toStringAsFixed(1)});

  String get slot => slotKey.tr;

  String get shortBlurb =>
      blurb.length > 30 ? '${blurb.substring(0, 29)}…' : blurb;

  String get heroLine => 'hero_line'.trParams({'blurb': blurb, 'day': '$day'});

  double get _macroKcal => protein * 4.0 + carbs * 4.0 + fat * 9.0;
  int get proteinPct => (protein * 4 / _macroKcal * 100).round();
  int get carbsPct => (carbs * 4 / _macroKcal * 100).round();
  int get fatPct => 100 - proteinPct - carbsPct;
}

class _CatInfo {
  final List<List<RawMeal>> plan;
  final int dailyTarget;
  final IconData tagIcon;
  final List<String> chips;
  final String note;
  const _CatInfo(
    this.plan,
    this.dailyTarget,
    this.tagIcon,
    this.chips,
    this.note,
  );
}

const Map<BMICategory, _CatInfo> _cats = {
  BMICategory.underweight: _CatInfo(
    kUnderweightPlan,
    2000,
    Icons.bolt_rounded,
    ['Energy Dense', 'High Protein', 'Healthy Fats'],
    'Add a glass of milk or a handful of nuts if you are still hungry.',
  ),
  BMICategory.normal: _CatInfo(kNormalPlan, 1800, Icons.eco_outlined, [
    'High Protein',
    'Balanced',
    'Heart Healthy',
  ], 'Swap ingredients freely to suit your taste and keep variety.'),
  BMICategory.overweight: _CatInfo(
    kOverweightPlan,
    1200,
    Icons.favorite_border_rounded,
    ['High Protein', 'High Fibre', 'Light & Lean'],
    'Fill half your plate with vegetables and eat slowly.',
  ),
  BMICategory.obese: _CatInfo(kObesePlan, 1100, Icons.favorite_border_rounded, [
    'Calorie Smart',
    'High Protein',
    'High Fibre',
  ], 'Choose water or herbal tea with meals and watch portion sizes.'),
};

class MealPlanData {
  MealPlanData._();

  static int get days => 7;

  /// Bundled dish photos an AI plan may pick from (file names, no extension).
  static List<String> get photoKeys {
    final keys = {
      for (final p in _mealPhotos.values)
        p.split('/').last.replaceAll('.webp', ''),
    }.toList();
    return keys..sort();
  }

  static List<MealInfo> aiMealsFor(
    BMICategory cat,
    String keyPrefix,
    int day,
    List<AiMeal> meals, {
    List<String> slots = _slots,
    int targetKcal = 0,
    String mealTiming = '',
  }) {
    final info = _cats[cat]!;
    final raw = [
      for (final m in meals.take(slots.length))
        RawMeal(
          m.name,
          m.blurb,
          m.kcal,
          m.protein,
          m.carbs,
          m.fat,
          m.tag,
          m.ingredients.map((i) => '${i[0]}|${i[1]}').join(';'),
        ),
    ];
    final dayTotal = raw.fold(0, (a, m) => a + m.kcal);
    // Gemini already aims at the target; only nudge small misses.
    final scale = targetKcal > 0 && dayTotal > 0
        ? (targetKcal / dayTotal).clamp(0.75, 1.3).toDouble()
        : 1.0;
    return [
      for (int i = 0; i < raw.length; i++)
        _build(
          cat,
          info,
          day,
          slots[i],
          raw[i],
          dayTotal,
          scale,
          keyPrefix: keyPrefix,
          // No bundled photo of this dish: a plain placeholder, never a
          // photo of something else.
          photo: meals[i].photo.isEmpty ? '' : '$_meals/${meals[i].photo}.webp',
          // An older plan's Openverse photo can show a place: hidden until
          // a food photo replaces it.
          imageUrl: MealImageFinder.isTrusted(meals[i].imageUrl)
              ? meals[i].imageUrl
              : '',
          badge: _badgeFor([
            meals[i].imageQuery,
            meals[i].name,
            meals[i].photo,
          ]),
          chips: meals[i].extraTags.isEmpty
              ? null
              : [
                  meals[i].tag,
                  ...meals[i].extraTags.take(2),
                ].where((t) => t.isNotEmpty).toList(),
          prepMinutes: meals[i].prepMinutes,
          mealTiming: mealTiming,
        ),
    ];
  }

  static List<MealInfo> mealsFor(
    BMICategory cat,
    int day, {
    int targetKcal = 0,
  }) {
    final info = _cats[cat]!;
    final raw = info.plan[(day - 1).clamp(0, 6)];
    final dayTotal = raw.fold(0, (a, m) => a + m.kcal);
    final scale = targetKcal > 0 ? targetKcal / dayTotal : 1.0;
    return [
      for (int i = 0; i < 3; i++)
        _build(cat, info, day, _slots[i], raw[i], dayTotal, scale),
    ];
  }

  static int _scaled(int v, double scale, {int step = 1}) =>
      ((v * scale) / step).round() * step;

  /// Translates the unit after the leading number, e.g. `1/2 cup`.
  static String _trQty(String qty) {
    final m = RegExp(r'^(\s*[\d/. ]*\d)(\s*)(.*)$').firstMatch(qty);
    if (m == null) return qty.tr;
    return '${m.group(1)}${m.group(2)}${m.group(3)!.tr}';
  }

  /// Scales the leading number of a quantity like `150g`, `1/2 cup`, `2 large`.
  static String _scaleQty(String qty, double scale) {
    if ((scale - 1).abs() < 0.04) return qty;
    final m = RegExp(r'^\s*(\d+(?:\.\d+)?)(?:/(\d+))?(.*)$').firstMatch(qty);
    if (m == null) return qty;
    var n = double.parse(m.group(1)!);
    final denom = m.group(2);
    if (denom != null) {
      n = n / double.parse(denom);
    }
    final rest = m.group(3)!;
    n *= scale;
    final isGrams = RegExp(r'^\s*g\b').hasMatch(rest) || rest.startsWith('g');
    if (isGrams) {
      final g = (n / 5).round() * 5;
      return '${g < 5 ? 5 : g}$rest';
    }
    n = ((n * 4).round() / 4).clamp(0.25, 100.0).toDouble();
    final whole = n.floor();
    final frac = n - whole;
    final fs = frac == 0.25 ? '1/4' : (frac == 0.5 ? '1/2' : '3/4');
    final text = frac == 0 ? '$whole' : (whole == 0 ? fs : '$whole $fs');
    return '$text$rest';
  }

  static MealInfo _build(
    BMICategory cat,
    _CatInfo info,
    int day,
    String slot,
    RawMeal r,
    int dayTotal,
    double scale, {
    String? keyPrefix,
    String? photo,
    String imageUrl = '',
    String? badge,
    List<String>? chips,
    int prepMinutes = 0,
    String mealTiming = '',
  }) {
    final key = '${keyPrefix ?? cat.name}_d${day}_$slot';
    final (clock, period) = MealSlots.timeOf(slot, mealTiming);
    photo ??= kMealPhotoOverrides[key] ?? _mealPhotos[r.name] ?? _fallbackPhoto;
    final prep = prepMinutes > 0 ? prepMinutes : _slotPrepMinutes[slot] ?? 15;
    return MealInfo(
      key: key,
      category: cat,
      day: day,
      slotKey: slot,
      name: r.name.tr,
      blurb: r.blurb.tr,
      kcal: _scaled(r.kcal, scale, step: 5),
      photo: photo,
      imageUrl: imageUrl,
      badge: badge ?? _badgeFor([r.name, photo]),
      tag: r.tag.tr,
      tagIcon: info.tagIcon,
      time: '$clock ${period.tr}',
      prep: 'min_prep'.trParams({'min': '$prep'}),
      // AI meals carry their own highlights; the plan-wide ones ("Light &
      // Lean", "High Fibre") may not be true of a given dish.
      chips:
          chips ??
          [
            r.tag,
            ...info.chips.where((c) => c != r.tag).take(2),
          ].map((c) => c.tr).toList(),
      protein: _scaled(r.p, scale),
      carbs: _scaled(r.c, scale),
      fat: _scaled(r.f, scale),
      target: (r.kcal * 100 / dayTotal).round().clamp(1, 99),
      ingredients: [
        for (final part in r.ing.split(';'))
          [part.split('|')[0].tr, _trQty(_scaleQty(part.split('|')[1], scale))],
      ],
      portion: scale,
      note: info.note.tr,
    );
  }
}
