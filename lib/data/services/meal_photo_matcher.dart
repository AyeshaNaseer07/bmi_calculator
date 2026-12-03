import 'meal_plan_rules.dart';

class MealPhotoMatcher {
  static const Map<String, String> _alsoShows = {
    'banana_oat_pancakes': 'wheat flour, egg, milk',
    'banana_pancakes': 'wheat flour, egg, milk',
    'beef_sweet_potato_wrap': 'wheat tortilla',
    'cheese_omelette_toast': 'egg, bread',
    'chia_pudding': 'milk',
    'chicken_fajita': 'wheat tortilla, cream',
    'chicken_quesadilla': 'wheat tortilla, cheese',
    'chicken_soup': 'crackers, wheat flour',
    'creamy_chicken_pasta': 'cream, cheese, wheat',
    'egg_avocado_toast': 'bread',
    'egg_white_wrap': 'wheat tortilla',
    'falafel_plate': 'hummus, sesame',
    'granola_yogurt_parfait': 'oats, nuts',
    'grilled_chicken_salad': 'cheese, bread',
    'grilled_veggie_wrap': 'wheat tortilla',
    'hummus_veggie_sandwich': 'bread, sesame',
    'lentil_curry': 'roti, milk',
    'mediterranean_chicken_bowl': 'cheese',
    'mushroom_scramble': 'egg, bread',
    'oatmeal_bowl': 'oats, almonds, nuts',
    'overnight_oats_jar': 'oats, milk',
    'peanut_butter_oats': 'oats, walnuts, nuts',
    'roast_chicken_mashed_potato': 'butter, milk',
    'shrimp_noodles': 'egg, wheat',
    'smoothie_bowl': 'oats, granola, nuts',
    'tuna_pasta': 'wheat',
    'tuna_salad': 'egg',
    'tuna_wrap': 'wheat tortilla, mayonnaise',
    'turkey_sandwich': 'bread',
    'veggie_omelette': 'egg',
    'veggie_scramble_toast': 'egg, bread',
  };

  static List<String> contentsOf(String photo) => [
    photo.replaceAll('_', ' '),
    ...?_alsoShows[photo]?.split(', '),
  ];

  static const Set<String> _breakfast = {
    'banana_oat_pancakes',
    'banana_pancakes',
    'cheese_omelette_toast',
    'chia_pudding',
    'cottage_cheese_fruit',
    'egg_avocado_toast',
    'egg_white_wrap',
    'granola_yogurt_parfait',
    'greek_yogurt_berries',
    'mushroom_scramble',
    'oatmeal_bowl',
    'overnight_oats_jar',
    'peanut_butter_oats',
    'smoothie_bowl',
    'veggie_omelette',
    'veggie_scramble_toast',
  };

  static const Set<String> _snacks = {
    'chia_pudding',
    'cottage_cheese_fruit',
    'granola_yogurt_parfait',
    'greek_yogurt_berries',
    'smoothie_bowl',
    'chickpea_salad',
    'hummus_veggie_sandwich',
  };

  static const Map<String, String> _looksLike = {
    'turkey_meatballs': 'meatball',
  };

  static const Set<String> _proteins = {
    'chicken',
    'beef',
    'lamb',
    'turkey',
    'fish',
    'shrimp',
    'egg',
  };

  static const Map<String, String> _same = {
    'daal': 'lentil',
    'dal': 'lentil',
    'dhal': 'lentil',
    'chana': 'chickpea',
    'chole': 'chickpea',
    'channa': 'chickpea',
    'mutton': 'lamb',
    'goat': 'lamb',
    'prawn': 'shrimp',
    'cod': 'fish',
    'salmon': 'fish salmon',
    'tuna': 'fish tuna',
    'yoghurt': 'yogurt',
    'curd': 'yogurt',
    'dahi': 'yogurt',
    'raita': 'yogurt',
    'lassi': 'yogurt smoothie',
    'porridge': 'oatmeal',
    'dalia': 'oatmeal',
    'daliya': 'oatmeal',
    'oats': 'oat oatmeal',
    'oatmeal': 'oat oatmeal',
    'omelet': 'omelette',
    'omelette': 'omelette egg',
    'anda': 'egg',
    'bhurji': 'scramble egg',
    'scrambled': 'scramble egg',
    'karahi': 'curry',
    'korma': 'curry',
    'salan': 'curry',
    'masala': 'curry',
    'biryani': 'rice quinoa',
    'pulao': 'rice quinoa',
    'chawal': 'rice',
    'palak': 'veggie curry',
    'saag': 'veggie curry',
    'scramble': 'scramble egg',
    'kofta': 'meatball',
    'kebab': 'meatball',
    'paratha': 'wrap',
    'roti': 'wrap',
    'chapati': 'wrap',
    'shawarma': 'wrap',
    'paneer': 'cheese',
    'apple': 'fruit',
    'berry': 'berries fruit',
    'berries': 'berries fruit',
    'mango': 'fruit',
    'vegetable': 'veggie',
    'vegetables': 'veggie',
    'veg': 'veggie',
    'sabzi': 'veggie curry',
    'greens': 'veggie',
    'noodles': 'noodle',
    'meatballs': 'meatball',
    'pancakes': 'pancake',
    'wraps': 'wrap',
  };

  static const Set<String> _weak = {
    'bowl',
    'plate',
    'veggie',
    'grilled',
    'baked',
    'roast',
    'steamed',
    'with',
  };

  static Set<String> _words(String text) => {
    for (final w in text.toLowerCase().split(RegExp(r'[^a-z]+')))
      if (w.length > 1) ...(_same[w] ?? w).split(' '),
  };

  static String best({
    required Iterable<String> allowed,
    required String name,
    required Iterable<String> ingredients,
    required String slot,
    Map<String, int> used = const {},
  }) {
    final dish = _words(name);
    final inside = _words(ingredients.join(' '));
    final fitting = slot == 'breakfast'
        ? _breakfast
        : (slot.endsWith('snack') ? _snacks : null);
    var pick = '';
    var top = double.negativeInfinity;
    for (final photo in allowed) {
      final shows = _words(_looksLike[photo] ?? photo.replaceAll('_', ' '));
      var score = 0.0;
      for (final w in shows) {
        final worth = _weak.contains(w) ? 0.3 : 1.0;
        if (dish.contains(w)) {
          score += 4 * worth;
        } else if (inside.contains(w)) {
          score += worth;
        }
        if (_proteins.contains(w) && !dish.contains(w) && !inside.contains(w)) {
          score -= 20;
        }
      }
      final suitsSlot = fitting != null
          ? fitting.contains(photo)
          : !_breakfast.contains(photo);
      if (suitsSlot) score += 2.5;
      score -= 0.2 * (used[photo] ?? 0);
      if (score > top) {
        top = score;
        pick = photo;
      }
    }
    return pick;
  }

  static List<List<String>> assign(
    List<List<CheckedMeal>> week,
    MealPlanRules rules,
  ) {
    final allowed = rules.photoKeys;
    final slots = rules.r.slots;
    final used = <String, int>{};
    for (final day in week) {
      for (final m in day) {
        final p = m.meal.photo;
        if (allowed.contains(p)) used[p] = (used[p] ?? 0) + 1;
      }
    }
    return [
      for (final day in week)
        [
          for (int s = 0; s < day.length; s++)
            if (allowed.contains(day[s].meal.photo))
              day[s].meal.photo
            else
              _count(
                used,
                best(
                  allowed: allowed,
                  name: '${day[s].englishName} ${day[s].meal.imageQuery}',
                  ingredients: [
                    day[s].meal.imageQueryGeneral,
                    ...day[s].englishItems,
                  ],
                  slot: s < slots.length ? slots[s] : '',
                  used: used,
                ),
              ),
        ],
    ];
  }

  static String _count(Map<String, int> used, String photo) {
    used[photo] = (used[photo] ?? 0) + 1;
    return photo;
  }
}
