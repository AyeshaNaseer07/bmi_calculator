import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:get/get.dart';

import '../data/models/user_profile_model.dart';
import 'meal_plan_controller.dart';
import '../data/services/localization_service.dart';
import '../data/services/remote_config_service.dart';
import '../data/services/storage_service.dart';
import '../data/services/subscription_service.dart';
import '../data/services/analytics_service.dart';

class AppController extends GetxController {
  final StorageService _storage = Get.find<StorageService>();

  StorageService get storage => _storage;
  late final SubscriptionService subscriptionService;

  RemoteConfigService get remoteConfigService {
    if (Get.isRegistered<RemoteConfigService>()) {
      return Get.find<RemoteConfigService>();
    }
    final service = RemoteConfigService(_storage);
    Get.put<RemoteConfigService>(service, permanent: true);
    return service;
  }

  final RxString selectedLanguage = 'en'.obs;
  final Rx<UnitSystem> unitSystem = UnitSystem.metric.obs;
  final RxBool notificationsEnabled = true.obs;
  final RxBool isPremium = false.obs;
  final RxBool onboardingSeen = false.obs;

  late final Future<void> subscriptionVerified;
  AppLifecycleListener? _lifecycle;

  @override
  void onInit() {
    super.onInit();
    subscriptionService = SubscriptionService(_storage);
    selectedLanguage.value = _storage.getLanguage();
    unitSystem.value = _storage.getUnitSystem();
    final isRemoteNotificationEnabled =
        remoteConfigService.isLocalNotificationEnabled;
    notificationsEnabled.value =
        isRemoteNotificationEnabled && _storage.getNotificationsEnabled();
    isPremium.value = _storage.getIsPremium();
    onboardingSeen.value = _storage.getOnboardingSeen();

    subscriptionService.onChanged = (premium) => isPremium.value = premium;
    subscriptionService.start();
    subscriptionVerified = subscriptionService.checkExpiry();
    _lifecycle = AppLifecycleListener(
      onResume: () => subscriptionService.checkExpiry(),
    );
  }

  @override
  void onClose() {
    _lifecycle?.dispose();
    subscriptionService.dispose();
    super.onClose();
  }

  void changeLanguage(String code) {
    selectedLanguage.value = code;
    AnalyticsService.log(AnalyticsService.languageChanged, {'language': code});
    _storage.setLanguage(code);
    LocalizationService.applyIntlLocale(code);
    final locale = LocalizationService.getLocaleFromLanguage(code);
    Get.updateLocale(locale);
  }

  void setUnitSystem(UnitSystem system) {
    unitSystem.value = system;
    _storage.setUnitSystem(system);
  }

  Future<PremiumPurchaseResult> upgradeToPremium(
    SubscriptionPlan plan,
    PaywallType paywall, {
    bool fromOnboarding = false,
    bool forMealWeeks = false,
  }) async {
    final remoteProductId = remoteConfigService.getProductId(plan, paywall);
    final params = {
      'plan': plan.name,
      'type': paywall.name,
      'product': remoteProductId,
    };
    AnalyticsService.log(AnalyticsService.purchaseStart, params);
    final weeks = plan == SubscriptionPlan.monthly
        ? MealPlanController.monthlyWeeks
        : MealPlanController.weeklyWeeks;
    final result = await subscriptionService.purchase(
      remoteProductId,
      allowWhileSubscribed: forMealWeeks,
      // Ask to Buy approved later still counts as this paywall's purchase.
      onApprovedLater: () {
        AnalyticsService.logPaywallPurchase(
          onboarding: fromOnboarding,
          productId: remoteProductId,
          plan: plan.name,
        );
        if (forMealWeeks) MealPlanController.to.unlockWeeks(weeks);
      },
    );
    if (forMealWeeks && result == PremiumPurchaseResult.purchased) {
      MealPlanController.to.unlockWeeks(weeks);
    }
    return result;
  }

  Future<PremiumRestoreResult> restorePurchases() =>
      subscriptionService.restore();

  void completeOnboarding() {
    onboardingSeen.value = true;
    AnalyticsService.log(AnalyticsService.onboardingComplete);
    _storage.setOnboardingSeen(true);
  }
}
