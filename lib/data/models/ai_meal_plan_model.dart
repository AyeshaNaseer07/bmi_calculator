/// One dish in an AI-generated meal plan.
class AiMeal {
  final String name;
  final String blurb;
  final int kcal;
  final int protein;
  final int carbs;
  final int fat;
  final String tag;

  final List<List<String>> ingredients;
  final String photo;
  final String imageQuery;
  final String imageQueryGeneral;
  final String imageUrl;
  final int photoVersion;
  final List<String> extraTags;
  final int prepMinutes;
  final String englishName;
  final List<String> englishItems;

  const AiMeal({
    required this.name,
    required this.blurb,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.tag,
    required this.ingredients,
    this.photo = '',
    this.imageQuery = '',
    this.imageQueryGeneral = '',
    this.imageUrl = '',
    this.photoVersion = 0,
    this.extraTags = const [],
    this.prepMinutes = 0,
    this.englishName = '',
    this.englishItems = const [],
  });

  AiMeal copyWith({String? photo, String? imageUrl, int? photoVersion}) =>
      AiMeal(
        name: name,
        blurb: blurb,
        kcal: kcal,
        protein: protein,
        carbs: carbs,
        fat: fat,
        tag: tag,
        ingredients: ingredients,
        photo: photo ?? this.photo,
        imageQuery: imageQuery,
        imageQueryGeneral: imageQueryGeneral,
        imageUrl: imageUrl ?? this.imageUrl,
        photoVersion: photoVersion ?? this.photoVersion,
        extraTags: extraTags,
        prepMinutes: prepMinutes,
        englishName: englishName,
        englishItems: englishItems,
      );

  Map<String, dynamic> toJson() => {
    'n': name,
    'b': blurb,
    'k': kcal,
    'p': protein,
    'c': carbs,
    'f': fat,
    't': tag,
    'i': ingredients,
    'ph': photo,
    if (imageQuery.isNotEmpty) 'iq': imageQuery,
    if (imageQueryGeneral.isNotEmpty) 'iqg': imageQueryGeneral,
    if (imageUrl.isNotEmpty) 'iu': imageUrl,
    if (photoVersion > 0) 'pv': photoVersion,
    if (extraTags.isNotEmpty) 'xt': extraTags,
    if (prepMinutes > 0) 'pm': prepMinutes,
    if (englishName.isNotEmpty) 'ne': englishName,
    if (englishItems.isNotEmpty) 'ie': englishItems,
  };

  factory AiMeal.fromJson(Map<String, dynamic> j) => AiMeal(
    name: j['n'] as String? ?? '',
    blurb: j['b'] as String? ?? '',
    kcal: (j['k'] as num?)?.toInt() ?? 0,
    protein: (j['p'] as num?)?.toInt() ?? 0,
    carbs: (j['c'] as num?)?.toInt() ?? 0,
    fat: (j['f'] as num?)?.toInt() ?? 0,
    tag: j['t'] as String? ?? '',
    ingredients: [
      for (final e in (j['i'] as List? ?? const []))
        if (e is List && e.length >= 2) [e[0].toString(), e[1].toString()],
    ],
    photo: j['ph'] as String? ?? '',
    imageQuery: j['iq'] as String? ?? '',
    imageQueryGeneral: j['iqg'] as String? ?? '',
    imageUrl: j['iu'] as String? ?? '',
    photoVersion: (j['pv'] as num?)?.toInt() ?? 0,
    extraTags: (j['xt'] as List?)?.whereType<String>().toList() ?? const [],
    prepMinutes: (j['pm'] as num?)?.toInt() ?? 0,
    englishName: j['ne'] as String? ?? '',
    englishItems: (j['ie'] as List?)?.whereType<String>().toList() ?? const [],
  );
}

class AiMealPlan {
  final String id;
  final String signature;
  final DateTime createdAt;
  final int totalWeeks;
  final Map<int, List<List<AiMeal>>> weeks;
  final List<String> slots;
  final int targetKcal;
  final String language;

  static const List<String> standardSlots = ['breakfast', 'lunch', 'dinner'];

  AiMealPlan({
    required this.id,
    required this.signature,
    required this.createdAt,
    required this.totalWeeks,
    this.slots = standardSlots,
    this.targetKcal = 0,
    this.language = '',
    Map<int, List<List<AiMeal>>>? weeks,
  }) : weeks = weeks ?? {};

  int get totalDays => totalWeeks * 7;

  bool hasWeek(int week) => weeks.containsKey(week);

  static int weekOfDay(int day) => (day - 1) ~/ 7 + 1;

  List<AiMeal>? mealsForDay(int day) {
    final w = weeks[weekOfDay(day)];
    if (w == null) return null;
    final i = (day - 1) % 7;
    return i < w.length ? w[i] : null;
  }

  List<String> usedNames({int? exceptWeek}) => [
    for (final e in weeks.entries)
      if (e.key != exceptWeek)
        for (final d in e.value)
          for (final m in d) m.name,
  ];

  Map<String, dynamic> toJson() => {
    'id': id,
    'signature': signature,
    'createdAt': createdAt.toIso8601String(),
    'totalWeeks': totalWeeks,
    'slots': slots,
    'targetKcal': targetKcal,
    if (language.isNotEmpty) 'language': language,
    'weeks': {
      for (final e in weeks.entries)
        '${e.key}': [
          for (final d in e.value) [for (final m in d) m.toJson()],
        ],
    },
  };

  factory AiMealPlan.fromJson(Map<String, dynamic> j) {
    final weeks = <int, List<List<AiMeal>>>{};
    final raw = j['weeks'] as Map<String, dynamic>? ?? const {};
    for (final e in raw.entries) {
      final n = int.tryParse(e.key);
      if (n == null) continue;
      weeks[n] = [
        for (final d in (e.value as List))
          [
            for (final m in (d as List))
              AiMeal.fromJson(m as Map<String, dynamic>),
          ],
      ];
    }
    final signature = j['signature'] as String? ?? '';
    return AiMealPlan(
      id: j['id'] as String? ?? '',
      signature: signature,
      createdAt:
          DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
      totalWeeks: (j['totalWeeks'] as num?)?.toInt() ?? 1,
      // Plans saved before meals per day was used have three meals.
      slots:
          (j['slots'] as List?)?.whereType<String>().toList() ?? standardSlots,
      // Older plans began their signature with the calorie target.
      targetKcal:
          (j['targetKcal'] as num?)?.toInt() ??
          signature
              .split('|')
              .take(2)
              .map(int.tryParse)
              .firstWhere((n) => n != null, orElse: () => null) ??
          0,
      language: j['language'] as String? ?? '',
      weeks: weeks,
    );
  }
}
