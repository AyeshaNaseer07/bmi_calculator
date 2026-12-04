import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdMobSdk {
  AdMobSdk._();

  static const Duration _initTimeout = Duration(seconds: 10);

  static Future<bool>? _ready;
  static Future<bool> get ready => _ready ?? Future.value(false);

  static void initialize() {
    _ready ??= () async {
      try {
        final status = await MobileAds.instance.initialize().timeout(
          _initTimeout,
        );
        debugPrint(
          '[AdMob] initialized: ${status.adapterStatuses.length} adapters',
        );
        return true;
      } catch (e) {
        debugPrint('[AdMob] init failed: $e');
        return false;
      }
    }();
  }

  /// Remote Config may still hold old AppLovin ids; only AdMob ids are used.
  static String resolveId(String remote, String fallback) =>
      remote.startsWith('ca-app-pub-') ? remote : fallback;
}
