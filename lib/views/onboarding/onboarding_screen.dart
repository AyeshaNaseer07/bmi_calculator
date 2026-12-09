import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../controllers/app_controller.dart';
import '../../core/constants/app_assets.dart';
import '../../core/routes/launch_flow.dart';
import '../../data/models/remote_model.dart';
import '../../data/services/analytics_service.dart';
import '../../data/services/remote_config_service.dart';
import '../widgets/ads/app_open_ad_manager.dart';
import '../widgets/ads/full_screen_native_ad_page.dart';
import '../widgets/ads/admob_native_ad.dart';
import '../widgets/ads/native_ad_card.dart';
import '../widgets/app_background.dart';
import '../widgets/animated_cta_button.dart';
import '../../core/utils/responsive.dart';
import '../widgets/next_button.dart';
import '../widgets/cta_arrow_lottie.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  bool _bmiAdAvailable = true;

  late final bool _showFullScreenAd = _resolveShowFullScreenAd();
  late bool _includeAdPage = _showFullScreenAd;

  @override
  void initState() {
    super.initState();
    AnalyticsService.log(AnalyticsService.firstScreenView);
    // Another try if it failed on the language screen; no-op if loading.
    if (_showFullScreenAd) NativeAds.preload(NativeAdPlacement.fullScreen);
  }

  bool _resolveShowFullScreenAd() {
    if (Get.isRegistered<AppController>() &&
        Get.find<AppController>().isPremium.value) {
      return false;
    }
    if (Get.isRegistered<RemoteConfigService>()) {
      return RemoteConfigService.to.isFullScreenNativeAdEnabled;
    }
    return remoteModel.isFullScreenNativeAdEnabled;
  }

  int get _totalPages => _includeAdPage ? 4 : 3;
  int get _adPageIndex => _includeAdPage ? 1 : -1;
  int get _firstContentIndex => _includeAdPage ? 2 : 1;

  /// One dot per content page; the full-screen ad page has no dot (the
  /// dots are hidden while it shows).
  static const int _dotCount = 3;
  int get _activeDot => _includeAdPage && _currentIndex > _adPageIndex
      ? _currentIndex - 1
      : _currentIndex;

  /// Step number for analytics, unchanged from before: when the ad page is
  /// enabled it still counts as step 2, so content pages log 1, 3, 4.
  int get _analyticsStep =>
      _showFullScreenAd && _activeDot >= 1 ? _activeDot + 2 : _activeDot + 1;

  /// The Next button was tapped: logged by the step it is on (1, 2, 3 ...).
  void _onCtaTap() {
    AnalyticsService.log(AnalyticsService.obCtaClick, {
      'step': '$_analyticsStep',
    });
    _onNext();
  }

  void _onNext() {
    if (_currentIndex == 0 && _includeAdPage) {
      final state = NativeAds.of(NativeAdPlacement.fullScreen).state.value;
      final hasAd =
          state == AdMobNativeAdState.loaded ||
          state == AdMobNativeAdState.loading;
      if (!hasAd) {
        // Drop the ad page, then slide straight to the next content page.
        setState(() => _includeAdPage = false);
        _syncAppOpenAdBlock();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _onNext();
        });
        return;
      }
    }
    if (_pageController.hasClients) {
      if (_currentIndex < _totalPages - 1) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
        );
      } else {
        _leaveOnboarding();
      }
    } else {
      _leaveOnboarding();
    }
  }

  void _leaveOnboarding() => LaunchFlow.afterOnboarding();

  /// No app open ad on return from the background while the full-screen
  /// native ad page is showing.
  void _syncAppOpenAdBlock() {
    AppOpenAdManager.instance.setFullScreenNativeAdShowing(
      _includeAdPage && _currentIndex == _adPageIndex,
    );
  }

  @override
  void dispose() {
    AppOpenAdManager.instance.setFullScreenNativeAdShowing(false);
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            PageView(
              controller: _pageController,

              physics: const NeverScrollableScrollPhysics(),
              onPageChanged: (index) {
                setState(() => _currentIndex = index);
                _syncAppOpenAdBlock();
              },
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  child: _bmiAdAvailable
                      ? KeyedSubtree(
                          key: const ValueKey('bmi_ad_slide'),
                          child: _buildBmiAdSlide(),
                        )
                      : KeyedSubtree(
                          key: const ValueKey('bmi_plain_slide'),
                          child: _buildContentSlide(
                            imagePath: AppAssets.onboarding1,
                            titlePrefix: 'bmi'.tr,
                            titleHighlight: 'calculator'.tr,
                            subtitle: 'track_your_bmi_monitor_your_progress'.tr,
                          ),
                        ),
                ),

                // Page 1: Full-Screen Native Ad (iPhone 13 mini - 59)
                if (_includeAdPage) FullScreenNativeAdPage(onNext: _onNext),

                // Page 2: Weight Tracking (iPhone 13 mini - 65)
                _buildContentSlide(
                  imagePath: AppAssets.onboarding2,
                  titlePrefix: 'weight_2'.tr,
                  titleHighlight: 'tracking'.tr,
                  subtitle: 'monitor_your_daily_weekly_and_monthly'.tr,
                ),

                // Page 3: Health Insights (iPhone 13 mini - 63)
                _buildContentSlide(
                  imagePath: AppAssets.onboarding3,
                  titlePrefix: 'health'.tr,
                  titleHighlight: 'insights'.tr,
                  subtitle: 'get_personalized_insights_to_build_healthier'.tr,
                ),
              ],
            ),

            if (_currentIndex != _adPageIndex)
              // Bottom Controls (Dot indicator & Next button) for Page 2 & 3
              if (_currentIndex >= _firstContentIndex ||
                  (_currentIndex == 0 && !_bmiAdAvailable))
                Positioned(
                  left: 24.w,
                  right: 24.w,
                  bottom: 20.h,
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Dot Indicator (one per content page)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_dotCount, (index) {
                            final isActive = index == _activeDot;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeInOut,
                              margin: EdgeInsets.symmetric(horizontal: 4.w),
                              width: 8.w,
                              height: 8.h,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4.r),
                                color: isActive
                                    ? const Color(0xFF24CCA7)
                                    : const Color(0xFFC7F3EA),
                              ),
                            );
                          }),
                        ),
                        SizedBox(height: 20.h),
                        // Next Gradient Button
                        _AnimatedGradientNextButton(onPressed: _onCtaTap),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  /// Builds Onboarding Slide 1 with illustration at top and native ad card at bottom
  Widget _buildBmiAdSlide() {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          SizedBox(height: 6.h),
          // Top Illustration
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Image.asset(AppAssets.onboarding1, fit: BoxFit.contain),
            ),
          ),
          SizedBox(height: 8.h),

          // Title: BMI Calculator
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: TextStyle(
                fontSize: 28.sp,
                fontFamily: 'Outfit',
                fontWeight: FontWeight.w700,
                color: Colors.black,
              ),
              children: [
                TextSpan(text: 'bmi'.tr),
                TextSpan(
                  text: 'calculator'.tr,
                  style: TextStyle(color: Color(0xFF24CCA7)),
                ),
              ],
            ),
          ),
          SizedBox(height: 4.h),

          // Subtitle
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w),
            child: Text(
              'track_your_bmi_monitor_your_progress'.tr,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.black.withValues(alpha: 0.85),
                fontSize: 13.sp,
                fontFamily: 'Outfit',
                fontWeight: FontWeight.w400,
                height: 1.35,
              ),
            ),
          ),
          SizedBox(height: 4.h),

          // Controls Row: Indicator Dots on Left & NextButton on Right
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Dot Indicator (one per content page)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(_dotCount, (index) {
                    final isActive = index == 0;
                    return Container(
                      margin: EdgeInsets.symmetric(horizontal: 4.w),
                      width: 8.w,
                      height: 8.h,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4.r),
                        color: isActive
                            ? const Color(0xFF24CCA7)
                            : const Color(0xFFC7F3EA),
                      ),
                    );
                  }),
                ),

                // Next Action Button
                NextButton(onNext: _onCtaTap),
              ],
            ),
          ),
          SizedBox(height: 6.h),

          // Bottom Native Ad (full-width light grey strip), directly under
          // the controls: no padding above the ad.
          Container(
            width: double.infinity,
            color: const Color(0xFFF7F7F7),
            // Runs to the bottom edge of the screen. The extra height is the
            // home indicator's area, which the ad keeps clear itself.
            child: NativeAdCard(
              placement: NativeAdPlacement.onboarding,
              height: 300.h + MediaQuery.paddingOf(context).bottom,
              backgroundColor: Colors.transparent,
              onAdAvailabilityChanged: (available) {
                // May fire during build (ads disabled) -> defer.
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  if (_bmiAdAvailable != available) {
                    setState(() => _bmiAdAvailable = available);
                  }
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Builds standard Onboarding Content Slide (Weight Tracking, Health Insights)
  Widget _buildContentSlide({
    required String imagePath,
    required String titlePrefix,
    required String titleHighlight,
    required String subtitle,
  }) {
    return Stack(
      children: [
        // Full background illustration - Top to Middle
        Positioned(
          top: 68.h,
          left: 0,
          right: 0,
          height: MediaQuery.of(context).size.height * 0.58,
          child: Image.asset(imagePath, fit: BoxFit.fitHeight),
        ),

        // Title and Subtitle positioned above the bottom controls
        Positioned(
          left: 24.w,
          right: 24.w,
          bottom: 126.h,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 32.sp,
                    fontFamily: 'Outfit',
                    fontWeight: FontWeight.w700,
                  ),
                  children: [
                    TextSpan(text: titlePrefix),
                    TextSpan(
                      text: titleHighlight,
                      style: const TextStyle(color: Color(0xFF24CCA7)),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 14.h),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.black.withOpacity(0.7),
                  fontSize: 12.sp,
                  fontFamily: 'SF Pro',
                  fontWeight: FontWeight.w400,
                ),
              ),
              SizedBox(height: 22.h),
            ],
          ),
        ),
      ],
    );
  }
}

class _AnimatedGradientNextButton extends StatefulWidget {
  final VoidCallback onPressed;

  const _AnimatedGradientNextButton({required this.onPressed});

  @override
  State<_AnimatedGradientNextButton> createState() =>
      _AnimatedGradientNextButtonState();
}

class _AnimatedGradientNextButtonState
    extends State<_AnimatedGradientNextButton> {
  bool _isAnimating = false;

  void _handleTap() {
    if (_isAnimating) return;
    _isAnimating = true;
    widget.onPressed();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _isAnimating = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedCtaButton(
      text: 'next'.tr,
      backgroundImage: AppAssets.btnRectangle,
      borderRadius: BorderRadius.circular(isTablet(context) ? 999 : 12.r),
      trailingIcon: CtaArrowLottie(size: 26.w),
      onPressed: _handleTap,
    );
  }
}
