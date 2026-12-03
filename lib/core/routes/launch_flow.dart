import 'package:get/get.dart';

import '../../controllers/app_controller.dart';
import '../../data/models/remote_model.dart';
import '../../data/services/remote_config_service.dart';
import 'app_routes.dart';

class LaunchFlow {
  LaunchFlow._();

  static RemoteModel get _config => Get.isRegistered<RemoteConfigService>()
      ? RemoteConfigService.to.current
      : remoteModel;

  static AppController get _app => Get.find<AppController>();

  static bool get isOnboardingEnabled => _app.onboardingSeen.value
      ? _config.isSecondTimeOnboarding
      : _config.isFirstTimeOnboarding;

  /// `language_screen`: whether the language screen follows the splash on
  /// every launch.
  static bool get isLanguageScreenEnabled => _config.isLanguageScreenEnabled;

  /// `onb_paywall_screen`; subscribers never get it.
  static bool get _showsPaywall =>
      _config.isOnbPaywallScreenEnabled && !_app.isPremium.value;

  /// Opens the first screen after the language screen or the splash.
  static void openNext() {
    if (_app.onboardingSeen.value && _app.isPremium.value) {
      Get.offAllNamed(AppRoutes.home);
    } else if (isOnboardingEnabled) {
      if (_showsPaywall && _config.isPaywallBeforeOnboarding) {
        _openPaywall(beforeOnboarding: true);
      } else {
        Get.offAllNamed(AppRoutes.onboarding);
      }
    } else if (_showsPaywall) {
      _openPaywall();
    } else {
      _finish();
    }
  }

  /// After the last onboarding page.
  static void afterOnboarding() {
    if (_showsPaywall && !_config.isPaywallBeforeOnboarding) {
      Get.toNamed(AppRoutes.paywall, arguments: {'fromOnboarding': true});
    } else {
      _finish();
    }
  }

  /// After a paywall of this flow is closed or bought from.
  static void afterPaywall({required bool beforeOnboarding}) {
    if (beforeOnboarding) {
      Get.offAllNamed(AppRoutes.onboarding);
    } else {
      _finish();
    }
  }

  static void _openPaywall({bool beforeOnboarding = false}) {
    Get.offAllNamed(
      AppRoutes.paywall,
      arguments: {'fromOnboarding': true, 'beforeOnboarding': beforeOnboarding},
    );
  }

  static void _finish() {
    _app.completeOnboarding();
    Get.offAllNamed(AppRoutes.home);
  }
}
