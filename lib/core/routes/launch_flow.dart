import 'package:get/get.dart';

import '../../controllers/app_controller.dart';
import '../../data/models/remote_model.dart';
import '../../data/services/remote_config_service.dart';
import 'app_routes.dart';

/// Where a launch goes once the language is chosen.
class LaunchFlow {
  LaunchFlow._();

  static bool get isOnboardingEnabled {
    final seen = Get.find<AppController>().onboardingSeen.value;
    if (Get.isRegistered<RemoteConfigService>()) {
      final config = RemoteConfigService.to;
      return seen
          ? config.isSecondTimeOnboardingEnabled
          : config.isFirstTimeOnboardingEnabled;
    }
    return seen
        ? remoteModel.isSecondTimeOnboarding
        : remoteModel.isFirstTimeOnboarding;
  }

  /// Opens home, onboarding or the paywall.
  static void openNext() {
    final app = Get.find<AppController>();
    if (app.onboardingSeen.value && app.isPremium.value) {
      Get.offAllNamed(AppRoutes.home);
    } else if (isOnboardingEnabled) {
      Get.offAllNamed(AppRoutes.onboarding);
    } else {
      Get.offAllNamed(AppRoutes.paywall, arguments: {'fromOnboarding': true});
    }
  }
}
