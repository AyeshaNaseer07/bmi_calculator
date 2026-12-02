import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/widgets.dart';

import '../../core/constants/app_contants.dart';

class AnalyticsService {
  AnalyticsService._();

  // Event names.
  static const onboardingComplete = 'onboarding_complete';
  static const firstScreenView = 'ob1_view';
  static const obCtaClick = 'ob_cta_click';
  static const paywallView = 'paywall_view';
  static const paywallContinueClick = 'paywall_continue_click';
  static const obPaywallContinueClick = 'ob_paywall_continue_click';
  static const innerPaywallContinueClick = 'inner_paywall_continue_click';
  static const paywallCrossClick = 'paywall_cross_click';
  static const dashboardView = 'dashboard_view';
  static const adClick = 'Custom_Ad_IMP';
  static const iap = 'Custom_IAP';
  static const obPurchase = 'OB_IAP_Count';
  static const innerPaywallPurchase = 'inner_paywall_purchase';
  static const purchaseStart = 'purchase_start';
  static const bmiCalculated = 'bmi_calculated';
  static const weightLogged = 'weight_logged';
  static const insightsGenerated = 'insights_generated';
  static const languageChanged = 'language_changed';
  static const profilePhotoUpdated = 'profile_photo_updated';
  static const recordsDeleted = 'history_records_deleted';

  static Future<void> log(String name, [Map<String, Object?>? params]) async {
    try {
      final clean = _clean(params);
      await FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: clean.isEmpty ? null : clean,
      );
    } catch (e) {
      debugPrint('Analytics "$name" skipped: $e');
    }
  }

  /// A tap on any ad. [adType]: `app_open`, `interstitial` or `native`.
  static Future<void> logAdClick(String adType, String? adUnitId) =>
      _logWithAppsFlyer(adClick, {'ad_type': adType, 'ad_unit_id': adUnitId});

  /// A tap on a paywall's continue button. [onboarding] is true only for the
  /// paywall shown in the launch flow; every other paywall is "inner".
  /// The old `paywall_continue_click` (Firebase only, [legacyType]) is kept so
  /// existing reports don't break.
  static Future<void> logPaywallContinueClick({
    required bool onboarding,
    required String legacyType,
    String? plan,
  }) async {
    unawaited(log(paywallContinueClick, {'type': legacyType}));
    await _logWithAppsFlyer(
      onboarding ? obPaywallContinueClick : innerPaywallContinueClick,
      {'plan': plan},
    );
  }

  /// A purchase made from a paywall: `OB_IAP_Count` for the launch-flow
  /// paywall, `inner_paywall_purchase` for any other. Firebase and AppsFlyer.
  static Future<void> logPaywallPurchase({
    required bool onboarding,
    required String productId,
    required String plan,
  }) => _logWithAppsFlyer(onboarding ? obPurchase : innerPaywallPurchase, {
    'product_id': productId,
    'plan': plan,
  });

  /// A completed purchase. Revenue isn't sent: AppsFlyer's purchase connector
  /// already reports it.
  static Future<void> logPurchase(String productId) =>
      _logWithAppsFlyer(iap, {'product_id': productId});

  /// Logs to both Firebase and AppsFlyer.
  static Future<void> _logWithAppsFlyer(
    String name,
    Map<String, Object?> params,
  ) async {
    await log(name, params);
    try {
      await appsflyerSdk?.logEvent(name, _clean(params));
    } catch (e) {
      debugPrint('AppsFlyer "$name" skipped: $e');
    }
  }

  static Map<String, Object> _clean(Map<String, Object?>? params) => {
    for (final e in (params ?? const <String, Object?>{}).entries)
      if (e.value != null) e.key: e.value!,
  };

  static Future<void> setUserProperty(String name, String? value) async {
    try {
      await FirebaseAnalytics.instance.setUserProperty(
        name: name,
        value: value,
      );
    } catch (e) {
      debugPrint('Analytics property "$name" skipped: $e');
    }
  }

  static Future<void> logScreen(String? name) async {
    if (name == null || name.isEmpty) return;
    try {
      await FirebaseAnalytics.instance.logScreenView(screenName: name);
    } catch (e) {
      debugPrint('Analytics screen "$name" skipped: $e');
    }
    if (_noCustomScreenEvent.contains(name)) return;
    await log(screenEventName(name));
  }

  static const _noCustomScreenEvent = {
    'language-selection',
    'onboarding',
    'paywall',
    'bmi-calculator',
    'add-weight',
    'health-insights',
  };

  static String screenEventName(String screen) {
    var s = screen
        .replaceAllMapped(RegExp(r'(?<=[a-z0-9])([A-Z])'), (m) => '_${m[1]}')
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    if (s.endsWith('_screen')) s = s.substring(0, s.length - 7);
    if (s.isEmpty || !RegExp(r'^[a-z]').hasMatch(s)) s = 's_$s';
    const suffix = '_view';
    if (s.length + suffix.length > 40) s = s.substring(0, 40 - suffix.length);
    return '$s$suffix';
  }
}

class AnalyticsRouteObserver extends NavigatorObserver {
  String? _name(Route<dynamic>? r) {
    final n = r?.settings.name;
    if (r is! PageRoute || n == null || n.isEmpty) return null;
    return n.startsWith('/') && n.length > 1 ? n.substring(1) : n;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      AnalyticsService.logScreen(_name(route));

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      AnalyticsService.logScreen(_name(newRoute));

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      AnalyticsService.logScreen(_name(previousRoute));
}
