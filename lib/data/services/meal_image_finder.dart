import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/ai_meal_plan_model.dart';

typedef FoundPhoto = ({String title, String url});

class MealImageFinder {
  final http.Client _client;

  MealImageFinder({http.Client? client}) : _client = client ?? http.Client();

  /// 3: only food photos; Openverse dropped, its titles don't say what a
  /// photo shows (queues, shops, a fox for "chilla").
  static const int photoVersion = 3;
  static bool needsPhoto(AiMeal m) =>
      !isTrusted(m.imageUrl) ||
      (m.photoVersion < photoVersion &&
          !m.imageUrl.startsWith('https://www.themealdb.com/'));

  /// A photo from a site still searched. Older plans saved Openverse
  /// photos, which can show places; those aren't shown.
  static bool isTrusted(String url) {
    final host = Uri.tryParse(url)?.host ?? '';
    return host == 'www.themealdb.com' || host.endsWith('.wikimedia.org');
  }

  static const Duration _timeout = Duration(seconds: 6);

  /// Wikimedia asks API clients to name themselves.
  static const Map<String, String> headers = {
    'User-Agent': 'MealPlanClient/1.0',
  };

  /// Thumbnail width: a standard Wikimedia size, sharp on the meal screen.
  static const int _thumbWidth = 960;
  final Map<String, Future<(List<FoundPhoto>, bool)>> _cache = {};

  /// Food photos for [query], and whether a site failed to answer.
  Future<(List<FoundPhoto>, bool)> find(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return Future.value((const <FoundPhoto>[], false));
    return _cache.putIfAbsent(q, () async {
      final found = await _lookup(q);
      if (found.$1.isEmpty && found.$2) {
        unawaited(Future(() => _cache.remove(q)));
      }
      return found;
    });
  }

  /// A photo URL for each meal: '' when no site has a food photo of it,
  /// null when a site didn't answer, so that isn't known yet.
  Future<List<String?>> pickAll(
    List<List<String>> meals, {
    bool Function(String title)? accept,
    Set<String>? used,
    Duration budget = const Duration(seconds: 30),
    int parallel = 6,
  }) async {
    final urls = List<String?>.filled(meals.length, null);
    final taken = {...?used};
    final pending = [for (int i = meals.length - 1; i >= 0; i--) i];

    Future<void> worker() async {
      while (pending.isNotEmpty) {
        final i = pending.removeLast();
        var repeat = '';
        var answered = true;
        for (final q in meals[i]) {
          final (photos, failed) = await find(q);
          if (failed) answered = false;
          final found = [
            for (final p in photos)
              if (accept == null || accept(p.title)) p.url,
          ];
          final fresh = found.where((u) => !taken.contains(u));
          if (fresh.isNotEmpty) {
            urls[i] = fresh.first;
            taken.add(fresh.first);
            break;
          }
          if (repeat.isEmpty && found.isNotEmpty) repeat = found.first;
        }
        if (urls[i] == null && (repeat.isNotEmpty || answered)) {
          urls[i] = repeat;
        }
      }
    }

    try {
      await Future.wait([for (int i = 0; i < parallel; i++) worker()])
          .timeout(budget);
    } on TimeoutException {
      pending.clear(); // stop the workers picking up more
      debugPrint('[MealImage] lookup budget used');
    }
    return List.of(urls);
  }

  static List<String> queriesFor({
    String query = '',
    String general = '',
    String name = '',
    String slot = '',
  }) {
    final out = <String>[];
    final tried = <String>{}; // folded, so "daal" isn't searched after "dal"
    String clean(String s) => s
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z ]+'), ' ')
        .replaceAll(RegExp(r' +'), ' ')
        .trim();
    void add(String q) {
      final t = clean(q);
      if (t.isEmpty) return;
      // A lone ingredient ("chicken", "egg") finds the animal or the raw
      // food, not a dish.
      if (!t.contains(' ') && !_dishWords.contains(_fold(t))) return;
      if (tried.add(t.split(' ').map(_fold).join(' '))) out.add(t);
    }

    final specific = [query, general, name].map(clean).toList();
    add(specific[0]);
    add(specific[1]);
    for (final q in specific) {
      final words = q.split(' ').where((w) => w.isNotEmpty).toList();
      for (int i = 1; i < words.length - 1; i++) {
        add(words.sublist(i).join(' '));
      }
      if (words.length > 2) add(words.sublist(0, 2).join(' '));
    }
    add(specific[2]);
    for (final q in specific) {
      for (final w in q.split(' ')) {
        if (_dishWords.contains(_fold(w))) add(w);
      }
    }
    // The kind of meal, for a food photo when the dish has none.
    out.addAll(
      switch (slot) {
        'breakfast' => ['healthy breakfast', 'breakfast'],
        _ when slot.endsWith('snack') => [
          'healthy snack',
          'fruit salad',
          'fruit bowl',
        ],
        _ => ['healthy meal', 'home cooked meal'],
      }.where((q) => !out.contains(q)),
    );
    return out;
  }

  Future<(List<FoundPhoto>, bool)> _lookup(String q) async {
    final out = <FoundPhoto>[];
    var failed = false;
    for (final source in [_wikipedia, _mealDb, _commons]) {
      if (out.length >= 2) break;
      try {
        for (final p in await source(q)) {
          if (!out.any((o) => o.url == p.url)) out.add(p);
        }
      } catch (e) {
        failed = true;
        debugPrint('[MealImage] "$q": $e');
      }
    }
    return (out, failed);
  }

  Future<List<FoundPhoto>> _wikipedia(String q) async {
    final uri = Uri.https('en.wikipedia.org', '/w/api.php', {
      'action': 'query',
      'format': 'json',
      'formatversion': '2',
      'generator': 'search',
      'gsrsearch': q,
      'gsrlimit': '5',
      'prop': 'pageimages|description',
      'piprop': 'thumbnail',
      'pithumbsize': '$_thumbWidth',
      'redirects': '1',
    });
    final pages = _pages(await _getJson(uri));
    // The short description says what the article is: "Pakistani dish",
    // or "Lake in Srinagar" for Dal Lake.
    return _matches(q, [
      for (final p in pages)
        (
          p['title'] as String?,
          (p['thumbnail'] as Map?)?['source'] as String?,
          (p['description'] as String?) ?? '',
        ),
    ]);
  }

  Future<List<FoundPhoto>> _commons(String q) async {
    final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
      'action': 'query',
      'format': 'json',
      'formatversion': '2',
      'generator': 'search',
      'gsrsearch': '$q filetype:bitmap',
      'gsrnamespace': '6',
      'gsrlimit': '10',
      'prop': 'imageinfo|categories',
      'iiprop': 'url',
      'iiurlwidth': '$_thumbWidth',
      'clshow': '!hidden',
      'cllimit': 'max',
    });
    final pages = _pages(await _getJson(uri));
    return _matches(q, [
      for (final p in pages)
        (
          p['title'] as String?,
          ((p['imageinfo'] as List?)?.firstOrNull as Map?)?['thumburl']
              as String?,
          [
            for (final c in (p['categories'] as List?) ?? const [])
              if (c is Map) c['title'] ?? '',
          ].join(' '),
        ),
    ]);
  }

  /// Search results of a MediaWiki query, best match first.
  static List<Map> _pages(Map<String, dynamic> j) {
    final pages = [...((j['query']?['pages'] as List?) ?? const [])]
        .whereType<Map>()
        .toList();
    pages.sort(
      (a, b) =>
          ((a['index'] as num?) ?? 99).compareTo((b['index'] as num?) ?? 99),
    );
    return pages;
  }

  Future<List<FoundPhoto>> _mealDb(String q) async {
    final uri = Uri.https('www.themealdb.com', '/api/json/v1/1/search.php', {
      's': q,
    });
    final meals = (await _getJson(uri))['meals'] as List?;
    // TheMealDB lists only dishes. Its search matches inside words
    // ("lassi" finds "Classic pudding"), so whole words are checked here.
    return _matches(
      q,
      [
        for (final m in meals ?? const [])
          if (m is Map)
            (m['strMeal'] as String?, m['strMealThumb'] as String?, ''),
      ],
      needFood: false,
    );
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final res = await _client.get(uri, headers: headers).timeout(_timeout);
    if (res.statusCode != 200) throw 'HTTP ${res.statusCode} from ${uri.host}';
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }

  /// Each result is (title, url, what the site says about it: description
  /// or categories). Only food is kept: a result whose title, photo file or
  /// description names a place or anything else (lake, street, temple,
  /// rower, logo) is skipped, and with [needFood] so is one whose
  /// description doesn't name a kind of food. A dish name in the title
  /// isn't enough: people and places share them ("Lassi Karonen",
  /// "Janata Dal", "Kheer Bhawani Temple").
  static List<FoundPhoto> _matches(
    String q,
    List<(String?, String?, String)> results, {
    bool needFood = true,
  }) {
    final words = _words(q);
    final out = <FoundPhoto>[];
    for (final (title, url, about) in results) {
      if (title == null || url == null || !url.startsWith('https://')) {
        continue;
      }
      // Drawings: logos, maps, symbols.
      if (url.toLowerCase().contains('.svg')) continue;
      final t = _words(title);
      final said = _words(about);
      final file = _words(Uri.tryParse(url)?.pathSegments.lastOrNull ?? '');
      if ({...t, ...said, ...file}.any(_notFood.contains)) continue;
      if (needFood && !said.any(_foodWords.contains)) continue;
      if (t.any((w) => _meat.contains(w) && !words.contains(w))) continue;
      if (!words.every(t.contains)) continue;
      out.add((title: title, url: url));
      if (out.length == 5) break;
    }
    return out;
  }

  /// Lower-case words, folded with [_fold].
  static Set<String> _words(String s) => {
    for (final w in s.toLowerCase().split(RegExp(r'[^a-z]+')))
      if (w.length > 1) _fold(w),
  };

  static String _fold(String w) {
    final s = w.length > 3 && w.endsWith('s') && !w.endsWith('ss')
        ? w.substring(0, w.length - 1)
        : w;
    return _spellings[s] ?? s;
  }

  static const Map<String, String> _spellings = {
    'daal': 'dal',
    'dhal': 'dal',
    'dahl': 'dal',
    'kabab': 'kebab',
    'kabob': 'kebab',
    'qeema': 'keema',
    'kheema': 'keema',
    'kadai': 'karahi',
    'kadhai': 'karahi',
    'yoghurt': 'yogurt',
    'omelet': 'omelette',
    'chapatti': 'chapati',
    'chole': 'chana',
    'channa': 'chana',
    'pulav': 'pulao',
    'pilau': 'pulao',
    'biriyani': 'biryani',
    'cheela': 'chilla',
    'chila': 'chilla',
    'daliya': 'dalia',
  };

  static const Set<String> _dishWords = {
    'soup',
    'curry',
    'salad',
    'omelette',
    'dal',
    'raita',
    'biryani',
    'pulao',
    'karahi',
    'kebab',
    'tikka',
    'haleem',
    'nihari',
    'korma',
    'keema',
    'kofta',
    'saag',
    'bhurji',
    'sabzi',
    'khichdi',
    'dalia',
    'chilla',
    'paratha',
    'chapati',
    'kheer',
    'lassi',
    'smoothie',
    'oatmeal',
    'porridge',
    'granola',
    'muesli',
    'pancake',
    'sandwich',
    'wrap',
    'stew',
    'parfait',
    'shakshuka',
    'frittata',
    'falafel',
    'hummu',
    'burrito',
    'taco',
    'quesadilla',
    'risotto',
    'pilaf',
    'shawarma',
    'noodle',
    'casserole',
    'tagine',
    'yogurt',
  };

  static const Set<String> _foodWords = {
    'food',
    'cuisine',
    'dish',
    'dishe',
    'meal',
    'breakfast',
    'lunch',
    'dinner',
    'supper',
    'soup',
    'stew',
    'salad',
    'sauce',
    'condiment',
    'dessert',
    'pudding',
    'cake',
    'pastry',
    'dumpling',
    'drink',
    'beverage',
    'bread',
    'flatbread',
    'snack',
    'recipe',
    'porridge',
    'pulse',
    'lentil',
    'legume',
    'vegetable',
    'fruit',
    'diet',
    'nutrition',
    'cooked',
    'fried',
    'grilled',
    'roasted',
    'baked',
    'curried',
    'currie',
    'platter',
    'plate',
    'bowl',
    'yogurt',
    'cheese',
    'dairy',
    // Kinds of food that dish descriptions name: "Egg dish", "Preparation
    // of oat groats", "South Asian sweet", "Middle Eastern dip".
    'curry',
    'kebab',
    'omelette',
    'sandwich',
    'pancake',
    'noodle',
    'pasta',
    'casserole',
    'smoothie',
    'egg',
    'rice',
    'oat',
    'cereal',
    'grain',
    'flour',
    'meat',
    'minced',
    'sweet',
    'confection',
    'confectionery',
    'dip',
    'spread',
  };

  static const Set<String> _notFood = {
    'sea',
    'ocean',
    'beach',
    'beache',
    'lake',
    'river',
    'waterfall',
    'mountain',
    'hill',
    'valley',
    'desert',
    'forest',
    'island',
    'bay',
    'coast',
    'harbour',
    'harbor',
    'port',
    'field',
    'sky',
    'sunset',
    'sunrise',
    'landscape',
    'panorama',
    'aerial',
    'skyline',
    'cityscape',
    'view',
    'boat',
    'ship',
    'village',
    'city',
    'citie',
    'town',
    'district',
    'province',
    'neighbourhood',
    'neighborhood',
    'suburb',
    'locality',
    'street',
    'road',
    'bridge',
    'station',
    'railway',
    'airport',
    'temple',
    'mosque',
    'church',
    'shrine',
    'fort',
    'palace',
    'tower',
    'building',
    'park',
    'market',
    'bazaar',
    'mandi',
    'restaurant',
    'hotel',
    'shop',
    'stall',
    'film',
    'movie',
    'album',
    'song',
    'band',
    'novel',
    'footballer',
    'cricketer',
    'politician',
    'actor',
    'actress',
    'people',
    'tribe',
    'caste',
    'surname',
    'language',
    'company',
    'party',
    'partie',
    'festival',
    'writer',
    'poet',
    'author',
    'singer',
    'musician',
    'player',
    'rower',
    'athlete',
    'artist',
    'painter',
    'painting',
    'portrait',
    'woman',
    'women',
    'child',
    'children',
    'kid',
    'girl',
    'boy',
    'student',
    'school',
    'crowd',
    'queue',
    'vendor',
    'seller',
    'eating',
    'specie',
    'animal',
    'bird',
    'map',
    'logo',
    'symbol',
    'flag',
    'emblem',
    'diagram',
    'serie',
    'television',
    'comic',
    'website',
  };

  static const Set<String> _meat = {
    'chicken',
    'beef',
    'pork',
    'lamb',
    'mutton',
    'goat',
    'veal',
    'duck',
    'turkey',
    'bacon',
    'ham',
    'sausage',
    'chorizo',
    'salami',
    'pepperoni',
    'steak',
    'mince',
    'meatball',
    'meat',
    'fish',
    'salmon',
    'tuna',
    'cod',
    'prawn',
    'shrimp',
    'crab',
    'lobster',
    'squid',
    'octopu',
    'mussel',
    'clam',
    'oyster',
    'anchovy',
    'sardine',
    'mackerel',
    'kebab',
    'gyro',
  };
}
