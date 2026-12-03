import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/widgets.dart';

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
  static final Completer<void> _firebaseReady = Completer<void>();

  /// Called by AppStartup once Firebase.initializeApp has finished (or failed).
  static void markFirebaseReady() {
    if (!_firebaseReady.isCompleted) _firebaseReady.complete();
  }

  /// Never wait forever if startup never gets that far.
  static Future<void> _whenReady() => _firebaseReady.isCompleted
      ? Future<void>.value()
      : _firebaseReady.future.timeout(
          const Duration(seconds: 15),
          onTimeout: () {},
        );

  static Future<void> log(String name, [Map<String, Object?>? params]) async {
    await _whenReady();
    try {
      final clean = <String, Object>{
        for (final e in (params ?? const <String, Object?>{}).entries)
          if (e.value != null) e.key: e.value!,
      };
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
      log(adClick, {'ad_type': adType, 'ad_unit_id': adUnitId});

  /// A tap on a paywall's continue button. [onboarding] is true only for the
  /// paywall shown in the launch flow; every other paywall is "inner".
  /// The old `paywall_continue_click` ([legacyType]) is kept so existing
  /// reports don't break.
  static Future<void> logPaywallContinueClick({
    required bool onboarding,
    required String legacyType,
    String? plan,
  }) async {
    unawaited(log(paywallContinueClick, {'type': legacyType}));
    await log(
      onboarding ? obPaywallContinueClick : innerPaywallContinueClick,
      {'plan': plan},
    );
  }

  /// A purchase made from a paywall: `OB_IAP_Count` for the launch-flow
  /// paywall, `inner_paywall_purchase` for any other.
  static Future<void> logPaywallPurchase({
    required bool onboarding,
    required String productId,
    required String plan,
  }) => log(onboarding ? obPurchase : innerPaywallPurchase, {
    'product_id': productId,
    'plan': plan,
  });

  /// A completed purchase.
  static Future<void> logPurchase(String productId) =>
      log(iap, {'product_id': productId});

  static Future<void> setUserProperty(String name, String? value) async {
    await _whenReady();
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
    await _whenReady();
    try {
      await FirebaseAnalytics.instance.logScreenView(screenName: name);
    } catch (e) {
      debugPrint('Analytics screen "$name" skipped: $e');
    }
    if (_noCustomScreenEvent.contains(name)) return;
    await log(screenEventName(name));
  }

  /// Screens that only get Firebase's built-in `screen_view`, no custom event.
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

/// Logs a `screen_view` for every named GetX route push / pop-back.
class AnalyticsRouteObserver extends NavigatorObserver {
  String? _name(Route<dynamic>? r) {
    final n = r?.settings.name;
    // Skip dialogs, sheets and unnamed routes.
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
