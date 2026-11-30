import '../models/ai_meal_plan_model.dart';
import 'meal_plan_generator.dart';

/// A generated meal plus the English words the checks read. Meals are
/// written in the user's language, so for other languages the generator
/// also asks for the English names of the dish and its ingredients.
class CheckedMeal {
  final AiMeal meal;
  final String englishName;
  final List<String> englishItems;

  /// Description and tags, when the meal is written in English.
  final List<String> englishNotes;

  const CheckedMeal(
    this.meal, {
    required this.englishName,
    required this.englishItems,
    this.englishNotes = const [],
  });

  /// [meal] as generated or saved. Its own text is read only when it is
  /// in English; otherwise its stored English names and photo query.
  factory CheckedMeal.of(AiMeal meal, {required bool english}) => CheckedMeal(
    meal,
    englishName: meal.englishName.isNotEmpty
        ? meal.englishName
        : (english ? meal.name : ''),
    englishItems: meal.englishItems.isNotEmpty
        ? meal.englishItems
        : (english ? [for (final i in meal.ingredients) i[0]] : const []),
    englishNotes: english
        ? [meal.blurb, meal.tag, ...meal.extraTags]
        : const [],
  );

  /// Every English text of the meal; each is checked on its own, so a
  /// phrase never runs from one ingredient into the next.
  List<String> get texts => [
    englishName,
    meal.imageQuery,
    meal.imageQueryGeneral,
    ...englishNotes,
    ...englishItems,
  ];

  List<String> get dishTexts => [englishName, meal.imageQuery, ...englishItems];
}

/// One rule a generated week breaks.
class MealProblem {
  final String message;

  /// An allergy, diet type, celiac or religious rule. A week with one of
  /// these is never shown.
  final bool unsafe;

  /// Day (0-6) and slot index of the meal, or null for a whole-week or
  /// whole-day problem.
  final int? day;
  final int? slot;

  const MealProblem(this.message, {this.unsafe = false, this.day, this.slot});

  MealProblem at(int day, int slot) =>
      MealProblem(message, unsafe: unsafe, day: day, slot: slot);

  bool isAt(Set<(int, int)> meals) =>
      day != null && slot != null && meals.contains((day!, slot!));

  @override
  String toString() => message;
}

/// Diet, allergy and medical rules for one user's meal plan: the guidance
/// the generator is given, and the checks every generated week must pass.
///
/// The checks read English words, so they are a safety net behind the
/// prompt, not a replacement for it. A registered dietitian should review
/// these rules.
class MealPlanRules {
  final MealPlanRequest r;
  MealPlanRules(this.r);

  bool has(String condition) => r.conditions.contains(condition);
  bool get _bloodSugar => has('diabetes') || has('pcos');
  bool get _lowSodium => has('high_bp') || has('heart') || has('kidney');
  bool get _lowSatFat => has('cholesterol') || has('heart');
  bool get _vegetarian => r.dietType == 'vegetarian' || r.dietType == 'vegan';
  bool get _noMeat => _vegetarian || r.dislikes.contains('meat');

  bool get _adult => r.age >= 18;
  bool get losingWeight =>
      _adult &&
      (r.healthGoal == 'loseWeight' ||
          ((r.bmiCategory == 'overweight' || r.bmiCategory == 'obese') &&
              r.healthGoal != 'maintainWeight' &&
              r.healthGoal != 'buildMuscle'));

  /// Halal food only: the user's country is Muslim-majority or the app is
  /// in Urdu or Arabic.
  bool get halal =>
      _muslimMajority.contains(r.region.toUpperCase()) ||
      r.language == 'Urdu' ||
      r.language == 'Arabic';

  /// Meals with beef, mutton, lamb or other red meat allowed in a week.
  int get redMeatLimit => (_lowSatFat || has('gout') || has('kidney')) ? 2 : 3;

  /// Meals with whole eggs (yolks) allowed in a week, or null for no limit.
  int? get wholeEggLimit => _lowSatFat ? 3 : null;

  // ── Prompt pieces ──

  String get country =>
      r.region.isEmpty ? '' : '${r.region.toUpperCase()} (ISO country code)';

  String get _where =>
      r.region.isEmpty ? "the user's region" : "the user's country";

  String get countryLine => r.region.isEmpty
      ? 'unknown: infer it from the app language and the notes, if you can'
      : country;

  String get allergyLine => r.allergies.isEmpty
      ? 'none'
      : r.allergies
            .map((a) {
              final hidden = _allergenSources[a];
              return hidden == null ? label(a) : '${label(a)} ($hidden)';
            })
            .join('; ');

  String get cuisineLine => switch (r.cuisine) {
    'south_asian' =>
      'South Asian (desi) home cooking as eaten in Pakistan, India and '
          'Bangladesh, such as daal, sabzi, chana, chicken karahi or tikka, '
          'qeema, yakhni, roti, raita and kachumber, made the healthy way '
          '(little oil, grilled or baked rather than fried). If the user\'s '
          'country is in South Asia, cook that country\'s own dishes; '
          'elsewhere, use ingredients easy to buy in $_where. No East Asian '
          'dishes. If the notes name a cuisine or country, follow them.',
    // Before South Asian was an option, desi users picked Asian.
    'asian' =>
      'Asian home cooking from across Asia (South, East and Southeast '
          'Asian), adapted to ingredients easy to buy in $_where. In South '
          'Asia (for example Pakistan, India or Bangladesh), make most meals '
          'desi home cooking and adapt other Asian dishes to local '
          'ingredients. If the notes name a cuisine or country, follow them.',
    'mediterranean' =>
      'Mediterranean (olive oil, vegetables, legumes, whole grains, fish or '
          'chicken, yogurt, herbs), made with ingredients easy to buy in '
          '$_where.',
    _ =>
      'no preference: healthy versions of everyday home cooking in $_where. '
          'If the notes name a cuisine or country, follow them.',
  };

  String get budgetLine => switch (r.budget) {
    'low' =>
      'low: cheap local staples (lentils, chickpeas, beans, eggs, seasonal '
          'vegetables, flour, chicken); nothing imported or specialty',
    'medium' =>
      'medium: everyday ingredients from a normal local market in $_where; '
          'avoid foods that are imported or costly there (for example tofu, '
          'turkey, quinoa, salmon, avocado or berries in South Asia)',
    'high' => 'high: any ingredients sold in $_where',
    _ => 'not specified: everyday local ingredients',
  };

  String get cookingLine => switch (r.cooking) {
    'quick' =>
      'quick: every meal takes 20 minutes or less in total (prep_min 20 or '
          'less)',
    'home_cooked' => 'home-cooked meals made from scratch',
    _ => 'no preference',
  };

  String get timingLine {
    final times = r.slots
        .map((s) {
          final (clock, period) = MealSlots.timeOf(s, r.mealTiming);
          return '${s.replaceAll('_', ' ')} $clock $period';
        })
        .join(', ');
    return '${label(r.mealTiming)}: $times';
  }

  /// Share of the day's calories for each meal slot.
  Map<String, double> get shares {
    final s = r.slots;
    final even = _bloodSugar;
    switch (s.length) {
      case 2:
        return even || r.mealTiming == 'early'
            ? {s[0]: 0.5, s[1]: 0.5}
            : {s[0]: 0.45, s[1]: 0.55};
      case 4:
        return const {
          'breakfast': 0.25,
          'lunch': 0.30,
          'snack': 0.15,
          'dinner': 0.30,
        };
      case 5:
        return const {
          'breakfast': 0.22,
          'morning_snack': 0.10,
          'lunch': 0.30,
          'afternoon_snack': 0.10,
          'dinner': 0.28,
        };
      default:
        // Blood sugar: spread evenly so no meal is much bigger than another.
        if (even) return {s[0]: 0.30, s[1]: 0.35, s[2]: 0.35};
        return switch (r.mealTiming) {
          'early' => {s[0]: 0.30, s[1]: 0.40, s[2]: 0.30},
          'late' => {s[0]: 0.25, s[1]: 0.35, s[2]: 0.40},
          _ => {s[0]: 0.30, s[1]: 0.35, s[2]: 0.35},
        };
    }
  }

  String get splitLine => [
    for (final e in shares.entries)
      '${e.key.replaceAll('_', ' ')} about '
          '${(r.targetKcal * e.value / 5).round() * 5} kcal '
          '(${(e.value * 100).round()}%)',
  ].join(', ');

  /// Rules for the user's medical conditions, one line each.
  List<String> get medicalGuidance => [
    for (final c in r.conditions)
      if (_conditionRules[c] != null) _conditionRules[c]!,
  ];

  /// General food rules for this user.
  List<String> get foodRules => [
    if (halal)
      'Halal only: never pork, ham, bacon, lard, gelatine from pork, or '
          'alcohol in any form (including cooking wine or mirin).',
    if (!_noMeat)
      'Vary the protein: red meat (beef, mutton, lamb) in at most '
          '$redMeatLimit meals this week; use chicken, '
          '${r.dislikes.contains('seafood') || r.allergies.contains('fish') ? '' : 'fish, '}'
          'eggs, daal, chana, beans and dairy the rest of the time.',
    if (wholeEggLimit != null)
      'Whole eggs in at most $wholeEggLimit meals this week; use egg whites '
          'otherwise.',
    if (losingWeight)
      'This is a weight-loss plan: plenty of vegetables, protein and fibre, '
          'little oil, no fried food or sugary drinks.',
    'Every meal has a protein and a vegetable or fruit.',
    'Never name, describe or picture a food the user must avoid, not even '
        'as a swap: write "Sunflower Seed Butter Oats", never "Peanut Butter '
        'Oats".',
  ];

  // ── Weekly protein plan ──
  //
  // Gemini is good at single dishes and bad at counting across a week, so
  // the app picks each meal's main protein. The plan already meets the
  // red-meat, egg and variety limits that [check] tests.

  static const _chicken = 'chicken';
  static const _redMeatGroup = 'red meat (beef, mutton or lamb)';
  static const _fishGroup = 'fish';
  static const _eggsGroup = 'eggs';
  static const _eggWhitesGroup = 'egg whites';
  static const _legumes = 'lentils, chickpeas or beans';
  static const _dairyMain = 'paneer, yogurt or cottage cheese';
  static const _dairyBreakfast = 'yogurt, milk or cottage cheese';
  static const _soyGroup = 'tofu, tempeh or soy chunks';

  /// Whether the user may eat [words] (no allergy, diet or dislike rule
  /// names them).
  bool _canEat(List<String> words) {
    for (final rule in [..._unsafeRules, ..._dislikeRules]) {
      if (rule.findIn(words) != null) return false;
    }
    return true;
  }

  late final Map<String, bool> _groupOk = {
    _chicken: _canEat(['chicken']),
    _redMeatGroup: _canEat(['beef', 'mutton', 'lamb']),
    _fishGroup: _canEat(['fish']),
    _eggsGroup: _canEat(['egg']),
    _eggWhitesGroup: _canEat(['egg white']),
    _legumes: _canEat(['lentil', 'chickpea', 'bean']),
    _dairyMain: _canEat(['paneer', 'yogurt']),
    _dairyBreakfast: _canEat(['yogurt', 'milk']),
    _soyGroup: _canEat(['tofu', 'soy']),
  };

  bool _ok(String group) => _groupOk[group] ?? false;

  /// Main protein of each meal, by day (0-6) and slot; empty when the
  /// user's rules leave nothing to plan with.
  late final List<List<String>> proteinPlan = _buildProteinPlan();

  /// Main meals (by day and slot) where a small portion of rice is fine,
  /// for diabetes or PCOS; every other meal has none.
  late final Set<(int, int)> riceMeals = _pickRiceMeals();

  List<List<String>> _buildProteinPlan() {
    final slots = r.slots;
    final mainSlots = [
      for (int i = 0; i < slots.length; i++)
        if (slots[i] != 'breakfast' && !MealSlots.isSnack(slots[i])) i,
    ];
    final n = 7 * mainSlots.length;
    final offset = (r.week - 1) * 3;
    final vegetarian = !_ok(_chicken) && !_ok(_redMeatGroup);

    // Main meals: counts for a 14-meal week, scaled to this plan.
    int scaled(int base) => (base * n / 14).round();
    final eggLimit = wholeEggLimit;
    final mains = <String, int>{
      if (_ok(_redMeatGroup))
        _redMeatGroup: scaled(2).clamp(0, redMeatLimit).toInt(),
      if (_ok(_fishGroup)) _fishGroup: scaled(2),
      // Fish's meals go to chicken when the user doesn't eat fish.
      if (_ok(_chicken)) _chicken: scaled(_ok(_fishGroup) ? 4 : 6),
      if (_ok(_eggsGroup) && eggLimit == null) _eggsGroup: scaled(1),
      if (_ok(_dairyMain)) _dairyMain: scaled(vegetarian ? 3 : 1),
      if (_ok(_soyGroup) && r.dietType == 'vegan') _soyGroup: scaled(2),
    };
    _fill(mains, n, [_legumes, _chicken, _dairyMain, _soyGroup, _eggsGroup]);

    // Breakfasts: whole eggs count toward the weekly egg limit.
    final mainEggs = mains[_eggsGroup] ?? 0;
    final breakfast = <String, int>{
      if (_ok(_eggsGroup))
        _eggsGroup: eggLimit == null ? 2 : (eggLimit - mainEggs).clamp(0, 2),
      if (_ok(_eggWhitesGroup) && eggLimit != null) _eggWhitesGroup: 2,
      if (_ok(_dairyBreakfast)) _dairyBreakfast: vegetarian ? 3 : 2,
    };
    final hasBreakfast = slots.contains('breakfast');
    if (hasBreakfast) {
      _fill(breakfast, 7, [
        _legumes,
        _dairyBreakfast,
        _eggWhitesGroup,
        _soyGroup,
      ]);
    }

    final mainList = _spread(mains, offset);
    final breakfastList = hasBreakfast ? _spread(breakfast, offset) : const [];
    if (mainList.length < n || (hasBreakfast && breakfastList.length < 7)) {
      return const [];
    }
    final snack = _snackLine;
    return [
      for (int d = 0; d < 7; d++)
        [
          for (int i = 0; i < slots.length; i++)
            if (slots[i] == 'breakfast')
              breakfastList[d]
            else if (MealSlots.isSnack(slots[i]))
              snack
            else
              mainList[d * mainSlots.length + mainSlots.indexOf(i)],
        ],
    ];
  }

  /// Sets the counts in [counts] to add up to [total], giving the rest to
  /// the first group in [fillers] the user can eat.
  void _fill(Map<String, int> counts, int total, List<String> fillers) {
    var sum = counts.values.fold(0, (a, b) => a + b);
    // Too many already (a short plan): trim the biggest groups.
    while (sum > total) {
      final big = counts.keys.reduce(
        (a, b) => counts[a]! >= counts[b]! ? a : b,
      );
      counts[big] = counts[big]! - 1;
      sum--;
    }
    final filler = fillers.firstWhere(_ok, orElse: () => '');
    if (filler.isEmpty || sum == total) return;
    counts[filler] = (counts[filler] ?? 0) + total - sum;
  }

  /// [counts] as a list where the same group is never twice in a row
  /// (when it can be avoided), rotated by [offset] so weeks differ.
  static List<String> _spread(Map<String, int> counts, int offset) {
    final left = {
      for (final e in counts.entries)
        if (e.value > 0) e.key: e.value,
    };
    final out = <String>[];
    while (left.isNotEmpty) {
      final keys = left.keys.toList()
        ..sort((a, b) {
          final byCount = left[b]!.compareTo(left[a]!);
          return byCount != 0 ? byCount : a.compareTo(b);
        });
      final pick = keys.firstWhere(
        (k) => out.isEmpty || k != out.last,
        orElse: () => keys.first,
      );
      out.add(pick);
      if (left[pick] == 1) {
        left.remove(pick);
      } else {
        left[pick] = left[pick]! - 1;
      }
    }
    if (out.isEmpty) return out;
    final o = offset % out.length;
    return [...out.sublist(o), ...out.sublist(0, o)];
  }

  String get _snackLine {
    final items = [
      'fruit',
      if (_ok(_dairyBreakfast)) 'yogurt',
      if (_canEat(['roasted chana'])) 'roasted chana',
      if (_canEat(['almonds', 'peanuts'])) 'a few nuts',
    ];
    return 'light snack (${items.join(', ')})';
  }

  Set<(int, int)> _pickRiceMeals() {
    final plan = proteinPlan;
    if (!_bloodSugar || plan.isEmpty) return const {};
    final mains = [
      for (int d = 0; d < 7; d++)
        for (int s = 0; s < r.slots.length; s++)
          if (r.slots[s] != 'breakfast' && !MealSlots.isSnack(r.slots[s]))
            (d, s),
    ];
    if (mains.length < 2) return mains.toSet();
    return {mains[mains.length ~/ 4], mains[(3 * mains.length) ~/ 4]};
  }

  /// The protein plan as prompt lines, one per day.
  List<String> get proteinPlanLines {
    final plan = proteinPlan;
    if (plan.isEmpty) return const [];
    return [
      for (int d = 0; d < 7; d++)
        'Day ${d + 1}: ${[for (int s = 0; s < r.slots.length; s++) '${r.slots[s].replaceAll('_', ' ')}: ${plan[d][s]}'
              '${riceMeals.contains((d, s)) ? ' (a small portion of brown or basmati rice is fine)' : ''}'].join('; ')}',
    ];
  }

  /// Words the checks reject for this user, by reason, for the prompt.
  List<String> get bannedWordLines {
    final lines = <String>[];
    final seen = <_FoodRule>{};
    void add(_FoodRule rule, String why) {
      if (seen.add(rule)) lines.add('$why: ${rule.terms.join(', ')}');
    }

    for (final rule in _unsafeRules) {
      add(rule, '${rule.name} (never)');
    }
    for (final rule in _dislikeRules) {
      add(rule, '${rule.name} (the user does not eat it)');
    }
    if (_bloodSugar) add(_highGi, 'high-GI or sugary (blood sugar)');
    if (_lowSodium) add(_salty, 'salty (low-salt diet)');
    if (_lowSatFat) add(_satFat, 'saturated fat (high cholesterol)');
    if (has('gout')) add(_purine, 'high purine (gout)');
    if (has('liver')) add(_alcohol, 'alcohol (liver disease)');
    if (has('liver') || has('gerd')) add(_deepFried, 'deep-fried');
    if (has('gerd')) add(_reflux, 'reflux triggers');
    if (losingWeight) {
      lines.add('tags for a weight-loss plan: ${_gainTags.join(', ')}');
    }
    return lines;
  }

  // ── Checks ──

  late final List<_FoodRule> _unsafeRules = [
    for (final a in r.allergies) _allergyRule(a),
    if (has('celiac')) _gluten,
    if (_vegetarian) ...[_meat, _fish, _shellfish],
    if (r.dietType == 'vegan') ...[_dairy, _eggs, _honey],
    if (halal) ...[_pork, _alcohol],
  ];

  late final List<_FoodRule> _dislikeRules = [
    for (final d in r.dislikes)
      ...switch (d) {
        'meat' => [_meat],
        'seafood' => [_fish, _shellfish],
        _ => [_FoodRule.typed(d)],
      },
  ];

  /// Whether a bundled photo or a photo found online may show this text.
  bool allowsPhoto(String title) {
    for (final rule in [..._unsafeRules, ..._dislikeRules]) {
      if (rule.find(title) != null) return false;
    }
    return true;
  }

  /// Bundled photo names this user's meals may use.
  List<String> get photoKeys => [
    for (final k in r.photoKeys)
      if (allowsPhoto(k.replaceAll('_', ' '))) k,
  ];

  /// Rules [week] breaks; empty when it passes every check.
  List<MealProblem> check(List<List<CheckedMeal>> week) {
    final problems = <MealProblem>[];
    final slots = r.slots;
    String at(int d, int s, CheckedMeal m) =>
        'Day ${d + 1} ${slots[s].replaceAll('_', ' ')} "${m.meal.name}"';

    final seen = <String, String>{};
    final earlier = {for (final n in r.avoidNames) _key(n)};
    final redMeat = <String>[];
    final wholeEggs = <String>[];
    final rice = <String>[];

    for (int d = 0; d < week.length; d++) {
      final day = week[d];
      final dayKcal = day.fold(0, (a, m) => a + m.meal.kcal);
      if (r.targetKcal > 0 &&
          (dayKcal - r.targetKcal).abs() > r.targetKcal * 0.10) {
        problems.add(
          MealProblem(
            'Day ${d + 1} totals $dayKcal kcal; it must be about '
            '${r.targetKcal} kcal.',
          ),
        );
      }
      for (int s = 0; s < day.length; s++) {
        final m = day[s];
        final where = at(d, s, m);
        final before = problems.length;

        problems.addAll(_unsafeIn(where, m));
        for (final rule in _dislikeRules) {
          final hit = rule.findIn(m.texts);
          if (hit != null) {
            problems.add(
              MealProblem(
                '$where has "$hit": the user does not eat ${rule.name}.',
              ),
            );
          }
        }
        problems.addAll(_medical(where, m));
        problems.addAll(_claims(where, m));

        final share = shares[slots[s]];
        if (share != null && dayKcal > 0) {
          final actual = m.meal.kcal / dayKcal;
          if ((actual - share).abs() > 0.10) {
            problems.add(
              MealProblem(
                '$where is ${(actual * 100).round()}% of the day\'s calories; '
                'it should be about ${(share * 100).round()}%.',
              ),
            );
          }
        }
        if (r.cooking == 'quick' && m.meal.prepMinutes > 20) {
          problems.add(
            MealProblem(
              '$where takes ${m.meal.prepMinutes} minutes; the user wants '
              'meals ready in 20 minutes or less.',
            ),
          );
        }

        final key = _key(m.meal.name);
        final first = seen[key];
        if (first != null) {
          problems.add(MealProblem('$where repeats $first in the same week.'));
        } else {
          seen[key] = where;
          if (earlier.contains(key)) {
            problems.add(
              MealProblem('$where was already used in a past week.'),
            );
          }
        }

        for (int i = before; i < problems.length; i++) {
          problems[i] = problems[i].at(d, s);
        }

        if (_redMeat.findIn(m.dishTexts) != null) redMeat.add(where);
        if (_wholeEgg.findIn(m.englishItems) != null) wholeEggs.add(where);
        if (_rice.findIn(m.dishTexts) != null) rice.add(where);
      }
    }

    if (!_noMeat && redMeat.length > redMeatLimit) {
      problems.add(
        MealProblem(
          'Red meat is in ${redMeat.length} meals (${redMeat.join(', ')}); '
          'use it in at most $redMeatLimit meals this week.',
        ),
      );
    }
    final eggLimit = wholeEggLimit;
    if (eggLimit != null && wholeEggs.length > eggLimit) {
      problems.add(
        MealProblem(
          'Whole eggs are in ${wholeEggs.length} meals '
          '(${wholeEggs.join(', ')}); the user has high cholesterol, so use '
          'whole eggs in at most $eggLimit meals and egg whites otherwise.',
        ),
      );
    }
    if (_bloodSugar && rice.length > 2) {
      problems.add(
        MealProblem(
          'Rice is in ${rice.length} meals (${rice.join(', ')}); for blood '
          'sugar use small portions of brown or basmati rice in at most 2 '
          'meals this week.',
        ),
      );
    }
    return problems;
  }

  /// Meals of a saved [week] that break an allergy, diet or religious rule.
  /// Nothing else is re-checked: a saved plan is only changed for safety.
  List<MealProblem> unsafeProblems(List<List<CheckedMeal>> week) => [
    for (int d = 0; d < week.length; d++)
      for (int s = 0; s < week[d].length && s < r.slots.length; s++)
        for (final p in _unsafeIn(
          'Day ${d + 1} ${r.slots[s].replaceAll('_', ' ')} '
          '"${week[d][s].meal.name}"',
          week[d][s],
        ))
          p.at(d, s),
  ];

  List<MealProblem> _unsafeIn(String where, CheckedMeal m) => [
    for (final rule in _unsafeRules)
      if (rule.findIn(m.texts) case final hit?)
        MealProblem(
          '$where contains or mentions "$hit": the user must never have '
          '${rule.name}.',
          unsafe: true,
        ),
  ];

  List<MealProblem> _medical(String where, CheckedMeal m) {
    final out = <MealProblem>[];
    void flag(_FoodRule rule, String why) {
      final hit = rule.findIn(m.dishTexts);
      if (hit != null) out.add(MealProblem('$where has "$hit": $why'));
    }

    if (_bloodSugar) {
      flag(
        _highGi,
        'the user has ${has('diabetes') ? 'diabetes' : 'PCOS'}, so use only '
        'low-GI carbs and no added sugar.',
      );
    }
    if (_lowSodium) {
      flag(_salty, 'the user needs a low-salt diet.');
      final ing = m.meal.ingredients;
      for (int k = 0; k < ing.length; k++) {
        final item = k < m.englishItems.length ? m.englishItems[k] : ing[k][0];
        final tsp = _teaspoons(ing[k][1]);
        if (_salt.find(item) != null && tsp != null && tsp > 0.26) {
          out.add(
            MealProblem(
              '$where uses ${ing[k][1]} salt; use at most 1/4 tsp per meal '
              '(low-salt diet).',
            ),
          );
        }
      }
    }
    if (_lowSatFat) {
      flag(
        _satFat,
        'the user has high cholesterol, so keep saturated fat low.',
      );
    }
    if (has('gout')) flag(_purine, 'the user has gout (low-purine diet).');
    if (has('liver')) {
      flag(_alcohol, 'the user has liver disease: no alcohol.');
      flag(_deepFried, 'the user has liver disease: no deep-fried food.');
    }
    if (has('gerd')) {
      flag(_deepFried, 'the user has acid reflux: no deep-fried food.');
      flag(_reflux, 'the user has acid reflux: avoid reflux triggers.');
    }
    return out;
  }

  /// Tags that the dish or the user's goal contradicts (English only).
  List<MealProblem> _claims(String where, CheckedMeal m) {
    if (r.language != 'English') return const [];
    final out = <MealProblem>[];
    for (final tag in [m.meal.tag, ...m.meal.extraTags]) {
      final t = _norm(tag);
      bool says(List<String> words) => words.any((w) => t.contains(_norm(w)));
      if (losingWeight && says(_gainTags)) {
        out.add(
          MealProblem(
            '$where is tagged "$tag", which is wrong for a weight-loss plan.',
          ),
        );
      }
      _FoodRule? against;
      if (says(['low gi', 'diabetic', 'diabetes', 'blood sugar'])) {
        against = _highGi;
      } else if (says(['low sodium', 'low salt', 'blood pressure'])) {
        against = _salty;
      } else if (says(['low fat', 'heart', 'cholesterol'])) {
        against = _satFat;
      } else if (says(['gluten free'])) {
        against = _gluten;
      } else if (says(['dairy free'])) {
        against = _dairy;
      }
      final hit = against?.findIn(m.dishTexts);
      if (hit != null) {
        out.add(MealProblem('$where is tagged "$tag" but has "$hit".'));
      }
    }
    return out;
  }

  /// Teaspoons in an amount like `1/2 tsp`, `1 1/2 teaspoons` or `2g`.
  static double? _teaspoons(String amount) {
    final m = RegExp(
      r'^\s*(\d+(?:\.\d+)?)(?:\s+(\d+)/(\d+)|/(\d+))?\s*([a-zA-Z]*)',
    ).firstMatch(amount);
    if (m == null) return null;
    var n = double.parse(m.group(1)!);
    if (m.group(4) != null) {
      n /= double.parse(m.group(4)!);
    } else if (m.group(2) != null) {
      n += double.parse(m.group(2)!) / double.parse(m.group(3)!);
    }
    final unit = m.group(5)!.toLowerCase();
    if (unit.startsWith('ts') || unit.startsWith('teasp')) return n;
    if (unit.startsWith('tb') || unit.startsWith('tablesp')) return n * 3;
    if (unit == 'g' || unit.startsWith('gram')) return n / 6;
    if (unit.startsWith('pinch')) return n * 0.06;
    return null;
  }

  /// Dish name for repeat checks: any script, case and spacing ignored.
  static String _key(String name) => name
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
      .trim();

  /// Setup keys such as `high_bp` or `lightlyActive` in plain words.
  static String label(String key) {
    const labels = {
      'high_bp': 'high blood pressure',
      'cholesterol': 'high cholesterol',
      'heart': 'heart disease',
      'kidney': 'kidney disease',
      'liver': 'liver disease',
      'thyroid': 'thyroid condition',
      'celiac': 'celiac disease',
      'gerd': 'acid reflux (GERD)',
      'pcos': 'PCOS',
      'anemia': 'anaemia (low iron)',
      'tree_nuts': 'tree nuts',
      'non_vegetarian': 'non-vegetarian',
      'other': 'any',
      'quick': 'quick meals under 20 minutes',
      'home_cooked': 'home-cooked meals',
      'no_preference': 'no preference',
      'lt5': 'under 5 hours',
      '5_6': '5-6 hours',
      '6_7': '6-7 hours',
      '7_8': '7-8 hours',
      '8_9': '8-9 hours',
      'gt9': 'over 9 hours',
      'lt1': 'under 1 litre',
      '1_1_5': '1-1.5 litres',
      '1_5_2': '1.5-2 litres',
      'gt2': 'over 2 litres',
      'early': 'early meals (breakfast by 8 AM)',
      'regular': 'regular schedule',
      'late': 'late meals (dinner after 9 PM)',
      'low': 'low',
      'medium': 'medium',
      'high': 'high',
      'none': 'none',
    };
    final k = key.trim();
    if (k.isEmpty) return 'not specified';
    final known = labels[k];
    if (known != null) return known;
    // camelCase / snake_case → words.
    return k
        .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
        .replaceAll('_', ' ')
        .toLowerCase();
  }

  static _FoodRule _allergyRule(String key) => switch (key) {
    'peanuts' => _peanut,
    'tree_nuts' => _treeNut,
    'dairy' => _dairy,
    'eggs' => _eggs,
    'gluten' => _gluten,
    'shellfish' => _shellfish,
    'soy' => _soy,
    'fish' => _fish,
    _ => _FoodRule.typed(key),
  };

  static const Set<String> _muslimMajority = {
    'AF',
    'AE',
    'AZ',
    'BD',
    'BH',
    'BN',
    'DJ',
    'DZ',
    'EG',
    'GM',
    'GN',
    'ID',
    'IQ',
    'IR',
    'JO',
    'KG',
    'KM',
    'KW',
    'KZ',
    'LB',
    'LY',
    'MA',
    'ML',
    'MR',
    'MV',
    'MY',
    'NE',
    'OM',
    'PK',
    'PS',
    'QA',
    'SA',
    'SD',
    'SN',
    'SO',
    'SY',
    'TJ',
    'TM',
    'TN',
    'TR',
    'UZ',
    'YE',
  };

  static const List<String> _gainTags = [
    'high energy',
    'energy dense',
    'energy boost',
    'energy booster',
    'weight gain',
    'bulking',
    'mass gain',
    'high calorie',
    'calorie dense',
    'calorie rich',
  ];

  static const Map<String, String> _allergenSources = {
    'peanuts':
        'peanuts, peanut butter or oil, groundnuts, satay, and sauces or '
        'sweets made with them',
    'tree_nuts':
        'almonds, cashews, walnuts, pistachios, hazelnuts, pecans, pine nuts, '
        'nut butters and nut milks, marzipan',
    'dairy':
        'milk, yogurt or dahi, raita, lassi, cheese, paneer, butter, ghee, '
        'cream, malai, whey, khoya',
    'eggs':
        'eggs, egg whites, omelettes, mayonnaise, and batters or baking made '
        'with egg',
    'gluten':
        'wheat (atta, maida), barley, rye, semolina, broken wheat, bread, '
        'roti, naan, paratha, pasta, wheat noodles, couscous, soy sauce',
    'shellfish':
        'shrimp, prawns, crab, lobster, mussels, clams, oysters, squid, '
        'oyster sauce, shrimp paste',
    'soy': 'soy, tofu, tempeh, edamame, soy sauce, miso, soy milk, soy chunks',
    'fish': 'all fish, fish sauce, anchovies, Worcestershire sauce',
  };

  static const Map<String, String> _conditionRules = {
    'diabetes':
        'Diabetes: only low-GI carbs (whole-wheat or multigrain flour, oats, '
        'barley, broken wheat, legumes, brown rice; at most 2 small portions '
        'of basmati rice a week). Never white rice, rice porridge or congee, '
        'rice noodles, white flour (maida), white bread or naan, potato as the '
        'main carb, sugar, honey, jaggery, syrups, juice or sweet sauces such '
        'as teriyaki, hoisin, sweet chilli or ketchup. Pair carbs with '
        'protein, fibre and non-starchy vegetables at every meal, keep carbs '
        'similar from meal to meal, and spread calories evenly. Tag a meal '
        '"Low GI" only if every carb in it is low GI.',
    'pcos':
        'PCOS: the same low-GI rules as for diabetes, with plenty of protein '
        'and fibre.',
    'high_bp':
        'High blood pressure (DASH style): at most 1/4 tsp added salt per '
        'meal, under 2,000 mg sodium a day. Flavour with herbs, spices, '
        'garlic, ginger and lemon. Never soy, teriyaki, oyster, fish or hoisin '
        'sauce, stock cubes, instant noodles or soups, pickles (achar), papad, '
        'chaat masala or black salt, ketchup, processed or cured meat, or '
        'salty cheese. Use plenty of vegetables, fruit, legumes and low-fat '
        'dairy. Tag a meal "Low Sodium" only if it really is.',
    'cholesterol':
        'High cholesterol: low saturated fat. Red meat in at most 2 meals a '
        'week, lean and trimmed; mostly skinless chicken, fish, legumes and '
        'egg whites; whole eggs in at most 3 meals a week. No ghee, butter, '
        'cream, malai, vanaspati, coconut cream, paratha, deep-fried food, or '
        'fatty or processed meat; cook with a little olive, canola or '
        'sunflower oil. Use plenty of oats, legumes and vegetables.',
    'heart':
        'Heart disease: follow both the high blood pressure and the high '
        'cholesterol rules.',
    'kidney':
        'Kidney disease: low salt (as for high blood pressure), moderate '
        'protein (about 0.8 g per kg body weight), red meat in at most 2 meals '
        'a week, and no large amounts of high-potassium or high-phosphorus '
        'foods (bananas, potatoes, tomatoes, oranges, dried fruit, nuts, '
        'processed cheese, cola). Never use salt substitutes.',
    'liver':
        'Liver disease: no alcohol in any form (including cooking wine or '
        'mirin), little added sugar, no deep-fried or very fatty food.',
    'thyroid':
        'Thyroid condition: not much soy; cook cabbage, broccoli and '
        'cauliflower rather than eating large amounts raw.',
    'gout':
        'Gout: low purine. Red meat in at most 2 meals a week; no organ meat '
        '(liver, kidney, brain), shellfish, sardines, anchovies, mackerel, '
        'beer or sugary drinks. Prefer low-fat dairy, eggs, legumes and '
        'vegetables.',
    'gerd':
        'Acid reflux (GERD): mild spice, low fat, no deep-fried food, little '
        'tomato, citrus, chocolate, mint, coffee or fizzy drinks; keep dinner '
        'moderate.',
    'anemia':
        'Anaemia: iron-rich foods at most meals (lean meat, chicken, lentils, '
        'chickpeas, beans, spinach, eggs) with vitamin C (lemon, tomato, '
        'peppers, guava, oranges); keep tea and coffee away from meals.',
    'celiac':
        'Celiac disease: strictly gluten-free. No wheat, barley, rye, atta, '
        'maida, semolina, bulgur, broken wheat, couscous, regular bread, roti, '
        'naan, pasta, wheat noodles or soy sauce (use tamari). Oats only if '
        'labelled gluten-free.',
  };
}

// ── Food word lists ──
//
// Text is matched as whole words, with plurals folded to the singular, so
// "eggs" matches "egg" but "eggplant" doesn't. `safe` phrases are removed
// before matching ("coconut milk" for dairy). Then a `freeOf` phrase is
// removed with the word after it ("dairy-free yogurt", "rice noodles" for
// gluten).

class _FoodRule {
  /// Shown in problem messages, e.g. "peanuts".
  final String name;
  final List<String> _terms;
  final List<String> _safe;
  final List<RegExp> _freeOf;

  _FoodRule(
    this.name,
    List<String> terms, {
    List<String> safe = const [],
    List<String> freeOf = const [],
  }) : _terms = terms.map(_norm).toList(),
       _safe = _longestFirst(safe.map(_norm)),
       _freeOf = [
         for (final p in _longestFirst(freeOf.map(_norm)))
           RegExp('${RegExp.escape(p.trimRight())}( [a-z]+)?(?= )'),
       ];

  /// A food the user typed, e.g. "sesame" or "okra, bitter gourd".
  factory _FoodRule.typed(String text) {
    final terms = <String>{};
    for (var part in text.toLowerCase().split(RegExp(r'[,;/&\n]| and | or '))) {
      part = part
          .replaceAll(
            RegExp(
              r"\b(i am|i'm|im|allergic|allergy|allergies|intolerant|"
              r'intolerance|to|no|avoid|i|dont|do not|like|hate|dislike|'
              r'eat|any|all|food|foods)\b',
            ),
            ' ',
          )
          .trim();
      if (part.length < 3 || part.split(RegExp(r'\s+')).length > 3) continue;
      terms.add(part);
      for (final w in _norm(part).trim().split(' ')) {
        terms.addAll(_typedExtras[w] ?? const []);
      }
    }
    return _FoodRule(text.trim(), terms.toList());
  }

  /// The words this rule looks for.
  List<String> get terms => [for (final t in _terms) t.trim()];

  /// The first term [text] contains, or null.
  String? find(String text) {
    var t = _norm(text);
    if (t.trim().isEmpty) return null;
    // Safe phrases first, so "makki ki roti" isn't cut to "roti".
    for (final s in _safe) {
      while (t.contains(s)) {
        t = t.replaceAll(s, ' ');
      }
    }
    for (final re in _freeOf) {
      t = t.replaceAll(re, '');
    }
    for (final term in _terms) {
      if (t.contains(term)) return term.trim();
    }
    return null;
  }

  String? findIn(Iterable<String> texts) {
    for (final text in texts) {
      final hit = find(text);
      if (hit != null) return hit;
    }
    return null;
  }
}

/// Lower-case singular words between single spaces, e.g. " egg white ".
String _norm(String s) {
  final words = s
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z]+'), ' ')
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map(_singular);
  return ' ${words.join(' ')} ';
}

String _singular(String w) {
  if (w.length <= 3) return w;
  if (w.endsWith('ies')) return '${w.substring(0, w.length - 3)}y';
  if (w.endsWith('oes') ||
      w.endsWith('ches') ||
      w.endsWith('shes') ||
      w.endsWith('xes') ||
      w.endsWith('sses')) {
    return w.substring(0, w.length - 2);
  }
  if (w.endsWith('ss') || w.endsWith('us') || w.endsWith('is')) return w;
  if (w.endsWith('s')) return w.substring(0, w.length - 1);
  return w;
}

/// Longer phrases first, so "rice flour" is removed before "rice".
List<String> _longestFirst(Iterable<String> phrases) =>
    phrases.toList()..sort((a, b) => b.length.compareTo(a.length));

List<String> _combos(List<String> firsts, List<String> seconds) => [
  for (final a in firsts)
    for (final b in seconds) '$a $b',
];

/// More words for allergies people often type in.
const Map<String, List<String>> _typedExtras = {
  'sesame': ['tahini', 'til', 'hummus', 'gingelly'],
  'mustard': ['sarson', 'mustard oil', 'mustard seed'],
  'corn': ['maize', 'makki', 'cornflour', 'corn starch', 'polenta'],
  'garlic': ['lehsan'],
  'onion': ['pyaz', 'shallot'],
  'mushroom': ['shiitake', 'portobello'],
};

final _peanut = _FoodRule(
  'peanuts',
  [
    'peanut',
    'groundnut',
    'monkey nut',
    'satay',
    'arachis',
    'mungphali',
    'moongphali',
  ],
  freeOf: ['peanut free'],
);

final _treeNut = _FoodRule(
  'tree nuts',
  [
    'nut',
    'almond',
    'walnut',
    'cashew',
    'pistachio',
    'pecan',
    'hazelnut',
    'macadamia',
    'brazil nut',
    'pine nut',
    'chilgoza',
    'praline',
    'marzipan',
    'nutella',
    'badam',
    'akhrot',
    'kaju',
    'pista',
  ],
  safe: ['water chestnut'],
  freeOf: ['nut free', 'tree nut free'],
);

final _dairy = _FoodRule(
  'dairy',
  [
    'dairy',
    'milk',
    'cheese',
    'paneer',
    'yogurt',
    'yoghurt',
    'curd',
    'dahi',
    'raita',
    'lassi',
    'butter',
    'buttermilk',
    'ghee',
    'cream',
    'whey',
    'casein',
    'kefir',
    'labneh',
    'ricotta',
    'mozzarella',
    'cheddar',
    'feta',
    'parmesan',
    'halloumi',
    'chaas',
    'khoya',
    'khoa',
    'malai',
    'kheer',
    'custard',
    'skyr',
    'mascarpone',
    'milkshake',
    'kulfi',
    'rabri',
    'firni',
    'tzatziki',
  ],
  safe: [
    'coconut milk',
    'almond milk',
    'oat milk',
    'soy milk',
    'soya milk',
    'rice milk',
    'cashew milk',
    'plant milk',
    'coconut cream',
    'cashew cream',
    'oat cream',
    'coconut yogurt',
    'soy yogurt',
    'almond yogurt',
    'peanut butter',
    'almond butter',
    'cashew butter',
    'nut butter',
    'seed butter',
    'sunflower butter',
    'cocoa butter',
    'butter bean',
    'butter lettuce',
  ],
  freeOf: ['dairy free', 'non dairy', 'vegan', 'plant based'],
);

final _eggs = _FoodRule(
  'eggs',
  [
    'egg',
    'omelette',
    'omelet',
    'frittata',
    'mayonnaise',
    'mayo',
    'meringue',
    'anda',
    'shakshuka',
    'quiche',
    'custard',
    'scramble',
    'scrambled',
    'eggnog',
    'aioli',
  ],
  safe: [
    'egg plant',
    'tofu scramble',
    'scrambled tofu',
    'chickpea scramble',
    'paneer scramble',
    'scrambled paneer',
  ],
  freeOf: ['egg free', 'eggless', 'vegan', 'flax', 'chia'],
);

final _gluten = _FoodRule(
  'gluten',
  [
    'gluten',
    'wheat',
    'atta',
    'maida',
    'flour',
    'bread',
    'breadcrumb',
    'toast',
    'roti',
    'chapati',
    'chapatti',
    'phulka',
    'naan',
    'paratha',
    'puri',
    'poori',
    'kulcha',
    'bhatura',
    'pita',
    'tortilla',
    'pasta',
    'spaghetti',
    'macaroni',
    'penne',
    'fusilli',
    'lasagna',
    'lasagne',
    'noodle',
    'vermicelli',
    'seviyan',
    'sevaiyan',
    'couscous',
    'bulgur',
    'semolina',
    'suji',
    'sooji',
    'rava',
    'daliya',
    'dalia',
    'barley',
    'jau',
    'rye',
    'spelt',
    'seitan',
    'farro',
    'freekeh',
    'cracker',
    'biscuit',
    'cake',
    'cupcake',
    'muffin',
    'bagel',
    'croissant',
    'pastry',
    'pizza',
    'dumpling',
    'samosa',
    'soy sauce',
    'teriyaki',
    'malt',
    'beer',
    'bran',
    'panko',
    'wonton',
    'udon',
    'ramen',
    'soba',
    'pancake',
    'waffle',
    'crepe',
    'sandwich',
    'bun',
    'rusk',
    'durum',
  ],
  safe: [
    'buckwheat',
    'tamari',
    'oat bran',
    'rice bran',
    'rice cake',
    'rice cracker',
    'rice paper',
    'makki ki roti',
  ],
  freeOf: [
    'gluten free',
    'grain free',
    'rice flour',
    'chickpea flour',
    'gram flour',
    'almond flour',
    'coconut flour',
    'corn flour',
    'maize flour',
    'millet flour',
    'sorghum flour',
    'tapioca flour',
    'potato flour',
    'quinoa flour',
    'buckwheat flour',
    'cassava flour',
    'arrowroot flour',
    'jowar flour',
    'bajra flour',
    'besan',
    'rice',
    'corn',
    'maize',
    'makki',
    'jowar',
    'bajra',
    'millet',
    'buckwheat',
    'quinoa',
    'tapioca',
    'cassava',
    'cauliflower',
    'zucchini',
    'glass',
    'kelp',
    'shirataki',
    'lentil',
    'chickpea',
    'bean',
  ],
);

final _soy = _FoodRule(
  'soy',
  [
    'soy',
    'soya',
    'soybean',
    'tofu',
    'tempeh',
    'edamame',
    'miso',
    'tamari',
    'teriyaki',
    'natto',
    'textured vegetable protein',
    'tvp',
    'nutrela',
    'yuba',
  ],
  freeOf: ['soy free', 'soya free'],
);

final _fish = _FoodRule(
  'fish',
  [
    'fish',
    'salmon',
    'tuna',
    'cod',
    'tilapia',
    'trout',
    'sardine',
    'mackerel',
    'anchovy',
    'haddock',
    'pollock',
    'halibut',
    'sea bass',
    'snapper',
    'catfish',
    'carp',
    'rohu',
    'pomfret',
    'hilsa',
    'surmai',
    'machli',
    'machhli',
    'herring',
    'swordfish',
    'mahi mahi',
    'barramundi',
    'kingfish',
    'basa',
    'hake',
    'worcestershire',
    'bonito',
    'dashi',
    'caviar',
    'roe',
    'surimi',
  ],
  freeOf: ['fish free'],
);

final _shellfish = _FoodRule(
  'shellfish',
  [
    'shellfish',
    'seafood',
    'shrimp',
    'prawn',
    'crab',
    'lobster',
    'crayfish',
    'crawfish',
    'langoustine',
    'mussel',
    'clam',
    'oyster',
    'scallop',
    'squid',
    'calamari',
    'octopus',
    'cuttlefish',
    'jhinga',
    'jheenga',
    'krill',
    'surimi',
  ],
  safe: ['oyster mushroom'],
);

/// Dish forms that are often made without meat, e.g. "lentil kebab".
const _meatlessForms = [
  'kebab',
  'kabab',
  'kabob',
  'kofta',
  'keema',
  'qeema',
  'mince',
  'sausage',
  'burger',
  'meatball',
  'nugget',
  'patty',
  'steak',
];

final _meat = _FoodRule(
  'meat',
  [
    'meat',
    'chicken',
    'beef',
    'mutton',
    'lamb',
    'goat',
    'veal',
    'pork',
    'bacon',
    'ham',
    'sausage',
    'salami',
    'pepperoni',
    'chorizo',
    'prosciutto',
    'pancetta',
    'turkey',
    'duck',
    'quail',
    'venison',
    'steak',
    'mince',
    'keema',
    'qeema',
    'kofta',
    'kebab',
    'kabab',
    'kabob',
    'nihari',
    'haleem',
    'meatball',
    'liver',
    'kaleji',
    'gelatin',
    'gelatine',
    'lard',
    'bone broth',
    'yakhni',
    'jerky',
    'brisket',
    'tripe',
    'paya',
    'paye',
    'shawarma',
    'gyro',
    'nugget',
  ],
  safe: [
    'goat cheese',
    'goat milk',
    'goat yogurt',
    'lamb lettuce',
    'coconut meat',
    'walnut meat',
    'hara bhara kabab',
    'hara bhara kebab',
    'malai kofta',
    ..._combos([
      'veg',
      'vegetable',
      'veggie',
      'paneer',
      'tofu',
      'soy',
      'soya',
      'chana',
      'dal',
      'daal',
      'lentil',
      'mushroom',
      'jackfruit',
      'lauki',
      'aloo',
      'potato',
      'beet',
      'beetroot',
      'chickpea',
      'bean',
      'cauliflower',
      'seitan',
    ], _meatlessForms),
  ],
  freeOf: [
    'meat free',
    'meatless',
    'plant based',
    'vegan',
    'vegetarian',
    'mock',
  ],
);

final _honey = _FoodRule('honey or other animal products', [
  'honey',
  'gelatin',
  'gelatine',
]);

final _pork = _FoodRule(
  'pork',
  [
    'pork',
    'ham',
    'bacon',
    'lard',
    'chorizo',
    'prosciutto',
    'pancetta',
    'gammon',
  ],
  safe: _combos(
    ['turkey', 'beef', 'chicken', 'halal', 'veggie', 'vegan', 'plant based'],
    ['ham', 'bacon', 'chorizo'],
  ),
);

final _alcohol = _FoodRule(
  'alcohol',
  [
    'alcohol',
    'wine',
    'beer',
    'rum',
    'vodka',
    'whisky',
    'whiskey',
    'brandy',
    'sake',
    'mirin',
    'liqueur',
    'sherry',
    'bourbon',
    'tequila',
    'cognac',
    'shaoxing',
  ],
  safe: ['wine vinegar', 'cider vinegar'],
  freeOf: ['non alcoholic', 'alcohol free'],
);

final _highGi = _FoodRule(
  'high-GI carbs or added sugar',
  [
    'white rice',
    'jasmine rice',
    'sticky rice',
    'glutinous rice',
    'sushi rice',
    'rice noodle',
    'rice vermicelli',
    'congee',
    'rice porridge',
    'rice cake',
    'puffed rice',
    'murmura',
    'cornflake',
    'maida',
    'white bread',
    'white flour',
    'refined flour',
    'naan',
    'sugar',
    'honey',
    'syrup',
    'jaggery',
    'gur',
    'shakkar',
    'molasses',
    'teriyaki',
    'sweet chili',
    'sweet chilli',
    'hoisin',
    'ketchup',
    'juice',
    'jam',
    'condensed milk',
    'mashed potato',
    'instant noodle',
    'instant oat',
    'sweetened',
    'caramel',
  ],
  safe: ['lemon juice', 'lime juice', 'juice of', 'sugar snap', 'snap pea'],
  freeOf: [
    'sugar free',
    'no sugar',
    'no added sugar',
    'low sugar',
    'reduced sugar',
    'without sugar',
    'whole wheat',
    'wholewheat',
    'whole grain',
    'wholegrain',
    'multigrain',
  ],
);

/// Rice other than brown, wild or vegetable "rice".
final _rice = _FoodRule(
  'rice',
  ['rice'],
  safe: [
    'brown rice',
    'wild rice',
    'red rice',
    'black rice',
    'cauliflower rice',
    'broccoli rice',
    'rice bran',
    'rice vinegar',
    'rice paper',
    'rice flour',
  ],
);

final _salty = _FoodRule(
  'high-sodium foods',
  [
    'soy sauce',
    'teriyaki',
    'oyster sauce',
    'fish sauce',
    'hoisin',
    'tamari',
    'worcestershire',
    'stock cube',
    'bouillon',
    'seasoning cube',
    'soup cube',
    'chicken powder',
    'msg',
    'ajinomoto',
    'maggi',
    'knorr',
    'instant noodle',
    'instant soup',
    'canned soup',
    'ramen',
    'miso',
    'kimchi',
    'pickle',
    'pickled',
    'achar',
    'papad',
    'chaat masala',
    'black salt',
    'kala namak',
    'salted',
    'bacon',
    'ham',
    'sausage',
    'salami',
    'pepperoni',
    'corned beef',
    'deli meat',
    'cold cut',
    'nugget',
    'smoked salmon',
    'processed cheese',
    'cheese slice',
    'ketchup',
    'anchovy',
  ],
  freeOf: [
    'low sodium',
    'reduced sodium',
    'low salt',
    'no salt',
    'no salt added',
    'salt free',
  ],
);

final _salt = _FoodRule(
  'salt',
  ['salt'],
  safe: ['low sodium salt', 'salt free'],
);

final _satFat = _FoodRule(
  'saturated or fried fat',
  [
    'ghee',
    'vanaspati',
    'banaspati',
    'dalda',
    'butter',
    'cream',
    'malai',
    'lard',
    'deep fried',
    'deep fry',
    'coconut cream',
    'palm oil',
    'full fat',
    'bacon',
    'sausage',
    'salami',
    'pepperoni',
    'fried chicken',
    'pakora',
    'samosa',
    'paratha',
    'puri',
    'poori',
    'bhatura',
    'halwa',
    'nihari',
    'paya',
    'brain',
    'maghaz',
    'egg yolk',
  ],
  safe: [
    'peanut butter',
    'almond butter',
    'cashew butter',
    'nut butter',
    'seed butter',
    'sunflower butter',
    'cocoa butter',
    'butter bean',
    'butter lettuce',
  ],
  freeOf: [
    'low fat',
    'fat free',
    'reduced fat',
    'light',
    'skimmed',
    'skim',
    'dairy free',
    'vegan',
    'air fried',
    'baked',
  ],
);

final _redMeat = _FoodRule(
  'red meat',
  [
    'beef',
    'mutton',
    'lamb',
    'goat',
    'veal',
    'pork',
    'steak',
    'keema',
    'qeema',
    'nihari',
    'paya',
    'paye',
    'brisket',
    'venison',
    'bacon',
    'ham',
    'sausage',
    'salami',
    'pepperoni',
  ],
  safe: [
    'goat cheese',
    'goat milk',
    'goat yogurt',
    'lamb lettuce',
    ..._combos(
      ['chicken', 'turkey', 'fish'],
      ['keema', 'qeema', 'sausage', 'salami', 'ham', 'steak', 'pepperoni'],
    ),
    ..._combos([
      'veg',
      'vegetable',
      'veggie',
      'soy',
      'soya',
      'tofu',
      'mushroom',
      'cauliflower',
      'paneer',
    ], _meatlessForms),
  ],
  freeOf: [
    'plant based',
    'vegan',
    'vegetarian',
    'meat free',
    'meatless',
    'mock',
  ],
);

/// Whole eggs (yolks), read from the ingredients only.
final _wholeEgg = _FoodRule(
  'whole eggs',
  ['egg', 'egg yolk', 'omelette', 'omelet', 'frittata', 'anda'],
  safe: ['egg white omelette', 'egg white omelet', 'egg white', 'egg plant'],
);

final _purine = _FoodRule(
  'high-purine foods',
  [
    'liver',
    'kaleji',
    'kidney',
    'brain',
    'maghaz',
    'tripe',
    'ojhri',
    'sweetbread',
    'sardine',
    'anchovy',
    'mackerel',
    'herring',
    'mussel',
    'scallop',
    'shrimp',
    'prawn',
    'crab',
    'lobster',
    'beer',
    'yeast extract',
    'cola',
    'soda',
    'juice',
  ],
  safe: [
    'kidney bean',
    'baking soda',
    'soda water',
    'lemon juice',
    'lime juice',
    'juice of',
  ],
);

final _deepFried = _FoodRule(
  'deep-fried food',
  [
    'deep fried',
    'deep fry',
    'pakora',
    'pakoda',
    'samosa',
    'french fry',
    'fried chicken',
    'tempura',
    'fritter',
    'puri',
    'poori',
    'bhatura',
    'jalebi',
    'kachori',
  ],
  freeOf: ['air fried', 'baked'],
);

final _reflux = _FoodRule(
  'reflux triggers',
  [
    'hot sauce',
    'sriracha',
    'coffee',
    'chocolate',
    'cola',
    'soda',
    'fizzy',
    'peppermint',
  ],
  safe: ['baking soda'],
);
