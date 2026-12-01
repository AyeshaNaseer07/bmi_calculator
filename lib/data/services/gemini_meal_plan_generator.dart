import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/ai_meal_plan_model.dart';
import 'meal_image_finder.dart';
import 'meal_photo_matcher.dart';
import 'meal_plan_generator.dart';
import 'meal_plan_rules.dart';

class GeminiMealPlanGenerator implements MealPlanGenerator {
  final String apiKey;
  final List<String> models;
  final http.Client _client;
  final MealImageFinder _images;

  GeminiMealPlanGenerator({
    required this.apiKey,
    required this.models,
    http.Client? client,
    MealImageFinder? images,
  }) : _client = client ?? http.Client(),
       _images = images ?? MealImageFinder(client: client);

  static const Duration _timeout = Duration(seconds: 120);
  static const List<Duration> _backoff = [
    Duration(seconds: 3),
    Duration(seconds: 8),
  ];

  @override
  Future<List<List<AiMeal>>> generateWeek(MealPlanRequest request) async {
    final rules = MealPlanRules(request);
    final week = await _run(request, rules);
    return _withImages(week, rules);
  }

  @override
  Future<List<List<AiMeal>>> replaceUnsafeMeals(
    MealPlanRequest request,
    List<List<AiMeal>> week,
  ) async {
    final rules = MealPlanRules(request);
    final english = _isEnglish(request);
    final saved = [
      for (final d in week)
        [for (final m in d) CheckedMeal.of(m, english: english)],
    ];
    final unsafe = rules.unsafeProblems(saved);
    if (unsafe.isEmpty) return week;
    final replace = {for (final p in unsafe) (p.day!, p.slot!)};

    final fixed = await _run(
      request,
      rules,
      first: _Repair(_weekJson(week, request.slots, english: english), unsafe),
      onlyListed: true,
      relevant: (p) => p.unsafe || p.isAt(replace),
      merge: (fresh) => [
        for (int d = 0; d < saved.length; d++)
          [
            for (int s = 0; s < saved[d].length; s++)
              replace.contains((d, s)) &&
                      d < fresh.length &&
                      s < fresh[d].length
                  ? fresh[d][s]
                  : saved[d][s],
          ],
      ],
    );
    return _withImages(fixed, rules, only: replace);
  }

  Future<List<List<CheckedMeal>>> _run(
    MealPlanRequest request,
    MealPlanRules rules, {
    _Repair? first,
    bool onlyListed = false,
    bool Function(MealProblem)? relevant,
    List<List<CheckedMeal>> Function(List<List<CheckedMeal>>)? merge,
  }) async {
    if (apiKey.isEmpty || models.isEmpty) {
      throw const MealPlanException('Gemini not configured', retryable: false);
    }
    MealPlanException? last;
    List<List<CheckedMeal>>? best;
    int bestProblems = 1 << 30;

    models:
    for (final model in models) {
      if (model != models.first) {
        debugPrint('[Gemini] trying fallback model "$model"');
      }
      var repair = first;
      for (int attempt = 1; attempt <= _backoff.length + 1; attempt++) {
        var wait = true;
        try {
          final text = await _generateOnce(
            request,
            rules,
            model,
            repair,
            onlyListed: onlyListed,
          );
          final parsed = _parseWeek(text, rules, request);
          final week = merge == null ? parsed : merge(parsed);
          final problems = [
            for (final p in rules.check(week))
              if (relevant == null || relevant(p)) p,
          ];
          if (problems.isEmpty) {
            debugPrint(
              '[Gemini] $model week ${request.week}: passed every check on '
              'attempt #$attempt',
            );
            return week;
          }

          debugPrint(
            '[Gemini] $model week ${request.week} #$attempt: '
            '${problems.length} rule problems, e.g. ${problems.first}',
          );
          if (!problems.any((p) => p.unsafe) &&
              problems.length < bestProblems) {
            best = week;
            bestProblems = problems.length;
          }
          repair = _Repair(text, problems);
          last = MealPlanException(
            'Week broke ${problems.length} rules: ${problems.first}',
          );
          wait = false; // a repair turn needs no backoff
        } on MealPlanException catch (e) {
          last = e;
          debugPrint('[Gemini] $model week ${request.week} #$attempt: $e');
          // Retired or misspelled model: go straight to the next one.
          if (e.statusCode == 404) break;
          // Bad key or bad request: another model won't fix it.
          if (!e.retryable) {
            if (best != null) break models;
            rethrow;
          }
        } on TimeoutException {
          last = MealPlanException('$model timed out');
          debugPrint('[Gemini] $model week ${request.week} #$attempt: timeout');
        } catch (e) {
          // No connection: retry, but another model won't help.
          last = MealPlanException('Network error: $e');
          debugPrint('[Gemini] week ${request.week} #$attempt: $e');
          if (attempt > _backoff.length) break models;
        }
        if (wait && attempt <= _backoff.length) {
          await Future.delayed(_backoff[attempt - 1]);
        }
      }
      // A safe week with small misses beats waiting on another model.
      if (best != null) break;
    }
    if (best != null) return best;
    throw last ?? const MealPlanException('Unknown error');
  }

  Future<String> _generateOnce(
    MealPlanRequest r,
    MealPlanRules rules,
    String model,
    _Repair? repair, {
    bool onlyListed = false,
  }) async {
    return _post(model, {
      'systemInstruction': {
        'parts': [
          {'text': _systemPrompt(r.language)},
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': _userPrompt(r, rules, withPlan: !onlyListed)},
          ],
        },
        if (repair != null) ...[
          {
            'role': 'model',
            'parts': [
              {'text': repair.reply},
            ],
          },
          {
            'role': 'user',
            'parts': [
              {
                'text': _repairPrompt(
                  repair.problems,
                  r.language,
                  onlyListed: onlyListed,
                ),
              },
            ],
          },
        ],
      ],
      'generationConfig': {
        'temperature': 0.6,
        'responseMimeType': 'application/json',
        'responseSchema': _schema(rules.photoKeys, r.slots, r.language),
      },
    });
  }

  /// Sends one request to [model] and returns the reply's text.
  Future<String> _post(String model, Map<String, dynamic> body) async {
    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/$model:generateContent',
    );
    final res = await _client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': apiKey,
          },
          body: jsonEncode(body),
        )
        .timeout(_timeout);

    if (res.statusCode != 200) {
      final retryable = res.statusCode == 429 || res.statusCode >= 500;
      throw MealPlanException(
        'HTTP ${res.statusCode}: ${_errorMessage(res.body)}',
        retryable: retryable,
        statusCode: res.statusCode,
      );
    }

    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    final block = decoded['promptFeedback']?['blockReason'];
    if (block != null) {
      throw MealPlanException('Blocked: $block');
    }
    final candidates = decoded['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) {
      throw const MealPlanException('No candidates returned');
    }
    final cand = candidates.first as Map<String, dynamic>;
    final finish = cand['finishReason'] as String?;
    if (finish != null && finish != 'STOP') {
      throw MealPlanException('Finished with $finish');
    }
    final parts = (cand['content']?['parts'] as List?) ?? const [];
    final text = parts
        .whereType<Map>()
        .where((p) => p['thought'] != true)
        .map((p) => p['text'] ?? '')
        .join();
    if (text.trim().isEmpty) {
      throw const MealPlanException('Empty response');
    }
    return text;
  }

  @override
  Future<List<List<AiMeal>>> fillMissingPhotos(
    MealPlanRequest request,
    List<List<AiMeal>> week,
  ) async {
    final english = _isEnglish(request);
    final missing = {
      for (int d = 0; d < week.length; d++)
        for (int s = 0; s < week[d].length; s++)
          if (MealImageFinder.needsPhoto(week[d][s])) (d, s),
    };
    return _withImages(
      [
        for (final d in week)
          [for (final m in d) CheckedMeal.of(m, english: english)],
      ],
      MealPlanRules(request),
      only: missing,
    );
  }

  @override
  Future<List<List<AiMeal>>> translateWeek(
    MealPlanRequest request,
    List<List<AiMeal>> week, {
    required String from,
  }) async {
    final meals = [for (final d in week) ...d];
    final english = from == 'English';
    final translated = await _withRetries((model) async {
      final text = await _post(model, _translation(meals, request.language));
      return _parseTranslation(text, meals, english: english);
    });
    var next = 0;
    return [
      for (final d in week)
        [for (int s = 0; s < d.length; s++) translated[next++]],
    ];
  }

  /// Runs [send] on each model in turn, retrying passing failures.
  Future<T> _withRetries<T>(Future<T> Function(String model) send) async {
    if (apiKey.isEmpty || models.isEmpty) {
      throw const MealPlanException('Gemini not configured', retryable: false);
    }
    MealPlanException? last;
    for (final model in models) {
      for (int attempt = 0; attempt <= _backoff.length; attempt++) {
        try {
          return await send(model);
        } on MealPlanException catch (e) {
          last = e;
          if (e.statusCode == 404) break;
          if (!e.retryable) rethrow;
        } on TimeoutException {
          last = MealPlanException('$model timed out');
        } catch (e) {
          last = MealPlanException('Network error: $e');
        }
        debugPrint('[Gemini] $model #${attempt + 1}: $last');
        if (attempt < _backoff.length) {
          await Future.delayed(_backoff[attempt]);
        }
      }
    }
    throw last ?? const MealPlanException('Unknown error');
  }

  static Map<String, dynamic> _translation(
    List<AiMeal> meals,
    String language,
  ) {
    const str = {'type': 'STRING'};
    const list = {'type': 'ARRAY', 'items': str};
    const fields = ['name', 'description', 'tag', 'extra_tags', 'items'];
    final source = jsonEncode({
      'meals': [
        for (final m in meals)
          {
            'name': m.name,
            'description': m.blurb,
            'tag': m.tag,
            'extra_tags': m.extraTags,
            'items': [for (final i in m.ingredients) i[0]],
          },
      ],
    });
    return {
      'systemInstruction': {
        'parts': [
          {
            'text':
                'You translate the meals of a nutrition app. Translate '
                'faithfully: never add, remove or swap a food.',
          },
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {
              'text':
                  'Translate every text below into $language, in its native '
                  'script. Return the same meals in the same order, each with '
                  'the same number of "extra_tags" and "items" in the same '
                  'order. Keep "name" and "description" short.\n\n$source',
            },
          ],
        },
      ],
      'generationConfig': {
        'temperature': 0.2,
        'responseMimeType': 'application/json',
        'responseSchema': {
          'type': 'OBJECT',
          'properties': {
            'meals': {
              'type': 'ARRAY',
              'items': {
                'type': 'OBJECT',
                'properties': {
                  'name': str,
                  'description': str,
                  'tag': str,
                  'extra_tags': list,
                  'items': list,
                },
                'required': fields,
                'propertyOrdering': fields,
              },
            },
          },
          'required': ['meals'],
        },
      },
    };
  }

  static List<AiMeal> _parseTranslation(
    String text,
    List<AiMeal> source, {
    required bool english,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } catch (e) {
      throw MealPlanException('Invalid JSON: $e');
    }
    final meals = decoded is Map ? decoded['meals'] : null;
    if (meals is! List || meals.length != source.length) {
      throw const MealPlanException('Translation lost meals');
    }
    return [
      for (int i = 0; i < source.length; i++)
        _translatedMeal(meals[i], source[i], english: english),
    ];
  }

  static AiMeal _translatedMeal(
    dynamic raw,
    AiMeal source, {
    required bool english,
  }) {
    if (raw is! Map) throw const MealPlanException('Missing meal');
    String str(Object? v) => _clean((v ?? '').toString());
    List<String> strings(Object? v) => [
      if (v is List)
        for (final e in v) str(e),
    ];
    final name = str(raw['name']);
    final items = strings(raw['items']);
    if (name.isEmpty ||
        items.length != source.ingredients.length ||
        items.any((i) => i.isEmpty)) {
      throw MealPlanException('Invalid translation: ${source.name}');
    }
    // The English wording stays the source's, so safety checks don't change.
    final checked = CheckedMeal.of(source, english: english);
    return source.withTextOf(
      AiMeal(
        name: name,
        blurb: str(raw['description']),
        kcal: source.kcal,
        protein: source.protein,
        carbs: source.carbs,
        fat: source.fat,
        tag: str(raw['tag']),
        ingredients: [
          for (int k = 0; k < items.length; k++)
            [items[k], source.ingredients[k][1]],
        ],
        extraTags: strings(raw['extra_tags'])
            .where((t) => t.isNotEmpty)
            .toList(),
        englishName: checked.englishName,
        englishItems: checked.englishItems,
      ),
    );
  }

  Future<List<List<AiMeal>>> _withImages(
    List<List<CheckedMeal>> week,
    MealPlanRules rules, {
    Set<(int, int)>? only,
  }) async {
    final slots = rules.r.slots;
    final usedUrls = <String>{};
    final usedPhotos = <String>{};
    final fresh = <(int, int)>[];
    for (int d = 0; d < week.length; d++) {
      for (int s = 0; s < week[d].length; s++) {
        final m = week[d][s].meal;
        if (only == null || only.contains((d, s))) {
          fresh.add((d, s));
        } else {
          if (m.imageUrl.isNotEmpty) usedUrls.add(m.imageUrl);
          if (m.photo.isNotEmpty) usedPhotos.add(m.photo);
        }
      }
    }
    AiMeal meal((int, int) at) => week[at.$1][at.$2].meal;

    final found = await _images.pickAll(
      [
        for (final at in fresh)
          MealImageFinder.queriesFor(
            query: meal(at).imageQuery,
            general: meal(at).imageQueryGeneral,
            name: week[at.$1][at.$2].englishName,
            slot: at.$2 < slots.length ? slots[at.$2] : '',
          ),
      ],
      accept: rules.allowsPhoto,
      used: usedUrls,
    );
    final urls = {for (int i = 0; i < fresh.length; i++) fresh[i]: found[i]};
    String shown((int, int) at) =>
        urls[at] ??
        (MealImageFinder.isTrusted(meal(at).imageUrl) ? meal(at).imageUrl : '');

    final photos = <(int, int), String>{};
    for (final withoutUrl in [true, false]) {
      for (final at in fresh) {
        final p = meal(at).photo;
        if (p.isEmpty || shown(at).isEmpty != withoutUrl) continue;
        if (usedPhotos.add(p)) photos[at] = p;
      }
    }

    return _withBundledPhotos([
      for (int d = 0; d < week.length; d++)
        [
          for (int s = 0; s < week[d].length; s++)
            CheckedMeal(
              urls.containsKey((d, s))
                  ? _withPhoto(meal((d, s)), urls[(d, s)], photos[(d, s)])
                  : meal((d, s)),
              englishName: week[d][s].englishName,
              englishItems: week[d][s].englishItems,
            ),
        ],
    ], rules);
  }

  static List<List<AiMeal>> _withBundledPhotos(
    List<List<CheckedMeal>> week,
    MealPlanRules rules,
  ) {
    final photos = MealPhotoMatcher.assign(week, rules);
    return [
      for (int d = 0; d < week.length; d++)
        [
          for (int s = 0; s < week[d].length; s++)
            week[d][s].meal.copyWith(photo: photos[d][s]),
        ],
    ];
  }

  static AiMeal _withPhoto(AiMeal m, String? url, String? photo) {
    if (url == null && MealImageFinder.isTrusted(m.imageUrl)) return m;
    return m.copyWith(
      photo: photo ?? '',
      imageUrl: url ?? '',
      photoVersion: MealImageFinder.photoVersion,
    );
  }

  static String _errorMessage(String body) {
    try {
      return (jsonDecode(body)['error']?['message'] as String?) ?? body;
    } catch (_) {
      return body.length > 200 ? body.substring(0, 200) : body;
    }
  }

  static bool _isEnglish(MealPlanRequest r) => r.language == 'English';

  // ── Parsing ──

  static List<List<CheckedMeal>> _parseWeek(
    String text,
    MealPlanRules rules,
    MealPlanRequest r,
  ) {
    final Map<String, dynamic> j;
    try {
      j = jsonDecode(text) as Map<String, dynamic>;
    } catch (e) {
      throw MealPlanException('Invalid JSON: $e');
    }
    final days = j['days'] as List?;
    if (days == null || days.length < 7) {
      throw MealPlanException('Expected 7 days, got ${days?.length ?? 0}');
    }
    final photoKeys = rules.photoKeys.toSet();
    final english = _isEnglish(r);
    return [
      for (final d in days.take(7))
        [
          for (final s in r.slots)
            _parseMeal((d as Map)[s], photoKeys, english: english),
        ],
    ];
  }

  static CheckedMeal _parseMeal(
    dynamic raw,
    Set<String> photoKeys, {
    required bool english,
  }) {
    if (raw is! Map) throw const MealPlanException('Missing meal');
    String str(String k) => (raw[k] ?? '').toString().trim();
    int n(String k) => (raw[k] is num) ? (raw[k] as num).round() : 0;

    final ingredients = <List<String>>[];
    final itemsEn = <String>[];
    for (final i in (raw['ingredients'] as List? ?? const [])) {
      if (i is! Map) continue;
      final item = _clean((i['item'] ?? '').toString());
      final amount = _clean((i['amount'] ?? '').toString());
      if (item.isEmpty || amount.isEmpty) continue;
      ingredients.add([item, amount]);
      final en = _clean((i['item_en'] ?? '').toString());
      itemsEn.add(en.isEmpty ? item : en);
    }
    final tag = _clean(str('tag'));
    final extraTags = <String>[];
    for (final t in (raw['extra_tags'] as List? ?? const [])) {
      final c = _clean(t.toString());
      final dup = [
        tag,
        ...extraTags,
      ].any((x) => x.toLowerCase() == c.toLowerCase());
      if (c.isNotEmpty && !dup && extraTags.length < 2) extraTags.add(c);
    }
    final meal = AiMeal(
      name: _clean(str('name')),
      blurb: _clean(str('description')),
      kcal: n('kcal'),
      protein: n('protein_g'),
      carbs: n('carbs_g'),
      fat: n('fat_g'),
      tag: tag,
      ingredients: ingredients,
      photo: photoKeys.contains(str('photo')) ? str('photo') : '',
      imageQuery: str('photo_query').toLowerCase(),
      imageQueryGeneral: str('photo_query_general').toLowerCase(),
      extraTags: extraTags,
      prepMinutes: n('prep_min').clamp(0, 240),
      // Kept so the saved plan can be re-checked in English later.
      englishName: english ? '' : _clean(str('name_en')),
      englishItems: english ? const [] : itemsEn,
    );
    if (meal.name.isEmpty ||
        meal.kcal < 80 ||
        meal.kcal > 2500 ||
        meal.protein < 0 ||
        meal.carbs < 0 ||
        meal.fat < 0 ||
        meal.protein + meal.carbs + meal.fat == 0 ||
        meal.ingredients.isEmpty) {
      throw MealPlanException('Invalid meal: ${meal.name}');
    }
    return CheckedMeal.of(meal, english: english);
  }

  static String _weekJson(
    List<List<AiMeal>> week,
    List<String> slots, {
    required bool english,
  }) => jsonEncode({
    'days': [
      for (int d = 0; d < week.length; d++)
        {
          'day': d + 1,
          for (int s = 0; s < slots.length && s < week[d].length; s++)
            slots[s]: _mealJson(week[d][s], english: english),
        },
    ],
  });

  static Map<String, dynamic> _mealJson(AiMeal m, {required bool english}) => {
    'name': m.name,
    if (!english)
      'name_en': m.englishName.isNotEmpty ? m.englishName : m.imageQuery,
    'description': m.blurb,
    'ingredients': [
      for (int k = 0; k < m.ingredients.length; k++)
        {
          'item': m.ingredients[k][0],
          if (!english)
            'item_en': k < m.englishItems.length
                ? m.englishItems[k]
                : m.ingredients[k][0],
          'amount': m.ingredients[k][1],
        },
    ],
    'tag': m.tag,
    'extra_tags': m.extraTags,
    'prep_min': m.prepMinutes,
    'kcal': m.kcal,
    'protein_g': m.protein,
    'carbs_g': m.carbs,
    'fat_g': m.fat,
    'photo': m.photo.isEmpty ? 'none' : m.photo,
    'photo_query': m.imageQuery,
    'photo_query_general': m.imageQueryGeneral.isNotEmpty
        ? m.imageQueryGeneral
        : m.imageQuery,
  };

  static String _clean(String s) =>
      s.replaceAll(RegExp(r'[|;]'), ',').replaceAll(RegExp(r'\s+'), ' ').trim();

  // ── Prompt ──
  static String _systemPrompt(String language) =>
      'You are a registered dietitian writing practical home meal plans for a '
      'BMI and nutrition app. Follow every rule in the request, in this '
      'order of priority: 1) allergies, diet type, religious food rules and '
      'medical rules; 2) the calorie target and meal split; 3) the user\'s '
      'cuisine, country, budget, cooking time, meal times and dislikes; '
      '4) variety. Use dishes people really cook at home in the user\'s '
      'country, from ingredients sold in its ordinary markets. Never use an '
      'ingredient the user is allergic to or any food that commonly contains '
      'it, and never name, describe or picture one, not even as a swap. Tags '
      'must be true for the dish. Nutrition numbers must be realistic for '
      'the listed ingredient amounts. Write all text the user reads in '
      '$language, in its own native script, even though this request is in '
      'English. Only the fields the request marks as English stay in English.';

  /// Units the app can translate and scale; see `meal_plan_data.dart`.
  static const String _units =
      'g, ml, cup, cups, tbsp, tsp, slice, slices, small, medium, large, '
      'pieces, pinch, handful, clove';

  static String _languageRule(String language) => language == 'English'
      ? 'Response language: English.'
      : 'Response language: $language. Every "name", "description", "tag", '
            '"extra_tags" entry and ingredient "item" MUST be written in '
            '$language, in its native script, never in English or romanised. '
            'The English examples below show meaning only: translate them. '
            'Only "name_en", "item_en", "photo", "photo_query", '
            '"photo_query_general" and "amount" stay in English.';

  static String _userPrompt(
    MealPlanRequest r,
    MealPlanRules rules, {
    bool withPlan = true,
  }) {
    String list(List<String> v, String none) =>
        v.isEmpty ? none : v.map(MealPlanRules.label).join(', ');
    final phase = _phase(r.week, r.totalWeeks);
    final minor = r.age < 18;
    final notes = r.notes.trim();
    final english = _isEnglish(r);
    final avoid = r.avoidNames.length > 300
        ? r.avoidNames.sublist(r.avoidNames.length - 300)
        : r.avoidNames;
    final medical = rules.medicalGuidance;
    final food = rules.foodRules;
    final proteins = withPlan ? rules.proteinPlanLines : const <String>[];
    final banned = rules.bannedWordLines;

    return '''
Create week ${r.week} of a ${r.totalWeeks}-week meal plan: 7 days, each with exactly ${r.slots.length} meals: ${r.slots.map(_slotName).join(', ')}.

${_languageRule(r.language)}

Phase for this week: $phase

User profile:
- Age: ${r.age}${minor ? ' (minor: no calorie restriction, support healthy growth)' : ''}
- Gender: ${r.gender}
- Height: ${r.heightCm.toStringAsFixed(0)} cm, weight: ${r.weightKg.toStringAsFixed(1)} kg
- BMI category: ${r.bmiCategory}
- Health goal: ${MealPlanRules.label(r.healthGoal)}
- Daily exercise / activity: ${_activity(r.activity)}. Scale portions, protein and carbohydrates to this activity.
- Country: ${rules.countryLine}
- Medical conditions: ${list(r.conditions, 'none')}
- Food allergies (NEVER use, in any form): ${rules.allergyLine}
- Diet type: ${MealPlanRules.label(r.dietType)}
- Preferred cuisine: ${rules.cuisineLine}
- Foods the user does not eat (never use): ${list(r.dislikes, 'none')}
- Cooking: ${rules.cookingLine}
- Budget: ${rules.budgetLine}
- Sleep: ${MealPlanRules.label(r.sleep)}, water intake: ${MealPlanRules.label(r.water)}
- Meal times: ${rules.timingLine}
${notes.isEmpty ? '' : '- User notes (follow them unless they break a safety rule): ${notes.length > 300 ? notes.substring(0, 300) : notes}\n'}
Calories: each day must total ${r.targetKcal} kcal (within 5%), split as: ${rules.splitLine}.
${r.slots.any(MealSlots.isSnack) ? 'Snacks are small, quick and need little or no cooking.\n' : ''}${medical.isEmpty ? '' : '\nMedical rules (follow strictly):\n${medical.map((m) => '- $m').join('\n')}\n'}
Food rules:
${food.map((f) => '- $f').join('\n')}
${proteins.isEmpty ? '' : '\nMain protein of each meal (use exactly this; it already meets the red-meat, egg and variety limits):\n${proteins.map((p) => '- $p').join('\n')}\n${rules.riceMeals.isEmpty ? '' : 'No rice in any other meal.\n'}'}${banned.isEmpty ? '' : '\nBanned words: the app rejects a meal if any of these words appear in its name, description, tags, ingredients or photo_query (plurals too). Look-alikes such as coconut milk, eggplant, oyster mushroom, brown rice or rice flour are fine.\n${banned.map((b) => '- $b').join('\n')}\n'}
Writing rules:
- Write every name, description, tag and ingredient in ${r.language}.${english ? '' : '\n- "name_en" and each "item_en": the same dish name and ingredient in English, used for safety checks.'}
- "name": a short dish name (max 4 words). "description": max 6 words.
- "tag": one true highlight of the dish (1-3 words), such as "High Protein", "High Fibre" or "Low GI", that fits the user's goal and conditions. "extra_tags": 1-2 more true highlights. Never claim what the ingredients don't support.
- "amount": ALWAYS in English: a number in digits 0-9, then one of these units and nothing else: $_units. For example "150g", "1/2 cup", "2 slices". The app translates the unit itself.
- 3 to 7 ingredients per meal.
- "prep_min": realistic total minutes to prepare and cook the meal.
- "photo": a photo name from the allowed list only if it shows this same dish; otherwise "none". Use each photo at most once this week.
- "photo_query": ALWAYS in English, whatever the language above. The common English name of the dish in 1-3 words, used to search photo websites such as Wikipedia, e.g. "lentil soup", "chicken karahi", "vegetable omelette", "yogurt parfait". Name the main food, not the cooking details.
- "photo_query_general": ALWAYS in English. A more common dish of the same kind in 1-2 words that surely has many photos online, used when the exact dish has none, e.g. "chicken curry", "dal", "omelette", "fruit salad".
- Every dish is new: never repeat a dish within this week.${avoid.isEmpty ? '' : ' Never reuse these dishes from earlier weeks: ${avoid.join(', ')}.'}

Before you answer, check every meal: no banned word anywhere; ${proteins.isEmpty ? 'its calories match the split' : 'its main protein and calories match the plan above'}; each day adds up to ${r.targetKcal} kcal; no dish is repeated${english ? '' : '; every name, description, tag and ingredient item is in ${r.language}'}.
''';
  }

  static String _repairPrompt(
    List<MealProblem> problems,
    String language, {
    bool onlyListed = false,
  }) {
    final shown = problems.take(30).map((p) => '- $p').join('\n');
    final more = problems.length > 30
        ? '\n- ...and ${problems.length - 30} more like these.'
        : '';
    final ask = onlyListed
        ? 'Return the whole week again in the same JSON format. Replace ONLY '
              'the meals named above, each with a new dish for the same meal '
              'that follows every rule, has the same main protein and about '
              'the same calories, and is not already in the week. Copy every '
              'other meal exactly as it is.'
        : 'Return the whole week again in the same JSON format. Replace every '
              'meal named above with a different dish that follows all the '
              'rules (keep each meal\'s share of the calories), fix the '
              'week-level problems, and keep the other meals as they are.';
    return 'That week breaks these rules:\n$shown$more\n\n$ask\n\n'
        '${_languageRule(language)}';
  }

  static String _slotName(String slot) => slot.replaceAll('_', ' ');

  /// Activity level with how often the user exercises.
  static String _activity(String key) => switch (key) {
    'sedentary' => 'sedentary (little or no exercise)',
    'lightlyActive' => 'lightly active (exercise 1-3 days a week)',
    'moderatelyActive' => 'moderately active (exercise 3-5 days a week)',
    'veryActive' => 'very active (exercise 6-7 days a week)',
    'extraActive' => 'extra active (hard daily exercise or a physical job)',
    _ => MealPlanRules.label(key),
  };

  static String _phase(int week, int total) {
    final p = week / total;
    if (week == 1 || p <= 0.34) {
      return 'Foundation - simple, familiar meals that are easy to start with.';
    }
    if (p <= 0.67) {
      return 'Progress - more variety and new flavours, keep protein high.';
    }
    return 'Sustain - flexible meals the user can keep cooking after the plan.';
  }

  // ── Response schema ──
  static Map<String, dynamic> _schema(
    List<String> photoKeys,
    List<String> slots,
    String language,
  ) {
    final english = language == 'English';
    const str = {'type': 'STRING'};
    // Text the user reads.
    final shown = {'type': 'STRING', 'description': 'Written in $language'};
    const integer = {'type': 'INTEGER'};
    final ingredient = {
      'type': 'OBJECT',
      'properties': {
        'item': shown,
        if (!english) 'item_en': str,
        'amount': str,
      },
      'required': ['item', if (!english) 'item_en', 'amount'],
      'propertyOrdering': ['item', if (!english) 'item_en', 'amount'],
    };
    final meal = {
      'type': 'OBJECT',
      'properties': {
        'name': shown,
        if (!english) 'name_en': str,
        'description': shown,
        'kcal': integer,
        'protein_g': integer,
        'carbs_g': integer,
        'fat_g': integer,
        'tag': shown,
        'extra_tags': {'type': 'ARRAY', 'items': shown},
        'prep_min': integer,
        'photo': {
          'type': 'STRING',
          'enum': [...photoKeys, 'none'],
        },
        'photo_query': str,
        'photo_query_general': str,
        'ingredients': {'type': 'ARRAY', 'items': ingredient},
      },
      'required': [
        'name',
        if (!english) 'name_en',
        'description',
        'kcal',
        'protein_g',
        'carbs_g',
        'fat_g',
        'tag',
        'extra_tags',
        'prep_min',
        'photo',
        'photo_query',
        'photo_query_general',
        'ingredients',
      ],
      'propertyOrdering': [
        'name',
        if (!english) 'name_en',
        'description',
        'ingredients',
        'tag',
        'extra_tags',
        'prep_min',
        'kcal',
        'protein_g',
        'carbs_g',
        'fat_g',
        'photo',
        'photo_query',
        'photo_query_general',
      ],
    };
    return {
      'type': 'OBJECT',
      'properties': {
        'days': {
          'type': 'ARRAY',
          'items': {
            'type': 'OBJECT',
            'properties': {'day': integer, for (final s in slots) s: meal},
            'required': ['day', ...slots],
            'propertyOrdering': ['day', ...slots],
          },
        },
      },
      'required': ['days'],
    };
  }
}

class _Repair {
  final String reply;
  final List<MealProblem> problems;
  const _Repair(this.reply, this.problems);
}
