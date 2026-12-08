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
  static const adImpression = 'Custom_Ad_IMP';
  static const iap = 'Custom_IAP';
  static const obPurchase = 'OB_IAP_Count';
  static const innerPaywallPurchase = 'inner_paywall_purchase';
  static const purchaseStart = 'purchase_start';
  static const onbPremiumContinueTap = 'onb_premium_continue_tap';
  static const innerPremiumContinueTap = 'inner_premium_continue_tap';
  static const onbPremiumPurchase = 'onb_premium_purchase';
  static const innerPremiumPurchase = 'inner_premium_purchase';
  static const onbWeeklyPurchased = 'onb_weekly_purchased';
  static const onbMonthlyPurchased = 'onb_monthly_purchased';
  static const innerWeeklyPurchased = 'inner_weekly_purchased';
  static const innerMonthlyPurchased = 'inner_monthly_purchased';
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

  static Future<void> logAdImpression(String adType, String? adUnitId) =>
      _logWithAppsFlyer(adImpression, {
        'ad_type': adType,
        'ad_unit_id': adUnitId,
      });
  static Future<void> logPaywallContinueClick({
    required bool onboarding,
    required String legacyType,
    String? plan,
  }) async {
    unawaited(log(paywallContinueClick, {'type': legacyType}));
    unawaited(
      _logWithAppsFlyer(
        onboarding ? onbPremiumContinueTap : innerPremiumContinueTap,
        {'plan': plan},
      ),
    );
    await _logWithAppsFlyer(
      onboarding ? obPaywallContinueClick : innerPaywallContinueClick,
      {'plan': plan},
    );
  }

  /// A paywall purchase: the existing per-paywall event, plus
  /// `onb_/inner_premium_purchase` and `onb_/inner_{weekly|monthly}_purchased`.
  static Future<void> logPaywallPurchase({
    required bool onboarding,
    required String productId,
    required String plan,
  }) async {
    final params = {'product_id': productId, 'plan': plan};
    final planEvent = switch (plan) {
      'weekly' => onboarding ? onbWeeklyPurchased : innerWeeklyPurchased,
      'monthly' => onboarding ? onbMonthlyPurchased : innerMonthlyPurchased,
      _ => null,
    };
    await Future.wait([
      _logWithAppsFlyer(onboarding ? obPurchase : innerPaywallPurchase, params),
      _logWithAppsFlyer(
        onboarding ? onbPremiumPurchase : innerPremiumPurchase,
        params,
      ),
      if (planEvent != null) _logWithAppsFlyer(planEvent, params),
    ]);
  }

  static Future<void> logPurchase(String productId) =>
      _logWithAppsFlyer(iap, {'product_id': productId});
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
