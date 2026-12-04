import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

enum AdMobNativeAdState { idle, loading, loaded, failed }

/// Corner radius shared by every native ad card (and its shimmer).
const double kNativeAdCornerRadius = 18;

const Color _kCtaColor = Color(0xFF2EC4B6);

class AdMobNativeAd {
  AdMobNativeAd(this.placement);

  /// Unique key for this ad, e.g. 'home'
  final String placement;

  final ValueNotifier<AdMobNativeAdState> state = ValueNotifier(
    AdMobNativeAdState.idle,
  );
  String? _adUnitId;
  NativeAd? _nativeAd;

  String? get adUnitId => _adUnitId;
  NativeAd? get nativeAd => _nativeAd;

  /// Called for each paid impression, e.g. to log revenue to AppsFlyer
  static void Function(AdMobNativeAd ad, String networkName, double revenue)?
  onRevenuePaid;

  /// Called for each impression
  static void Function(AdMobNativeAd ad)? onImpression;

  /// Called when the user taps the ad and leaves the app
  static void Function(AdMobNativeAd ad)? onAdClicked;

  bool get isLoadingOrLoaded =>
      state.value == AdMobNativeAdState.loading ||
      state.value == AdMobNativeAdState.loaded;

  /// Starts loading the ad, ideally a screen or two before it is shown
  void preload(String adUnitId) {
    if (!Platform.isIOS || isLoadingOrLoaded) return;

    _adUnitId = adUnitId;
    state.value = AdMobNativeAdState.loading;
    final ad = NativeAd(
      adUnitId: adUnitId,
      request: const AdRequest(),
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.medium,
        mainBackgroundColor: Colors.white,
        cornerRadius: kNativeAdCornerRadius,
        callToActionTextStyle: NativeTemplateTextStyle(
          textColor: Colors.white,
          backgroundColor: _kCtaColor,
          style: NativeTemplateFontStyle.bold,
          size: 15,
        ),
      ),
      listener: NativeAdListener(
        onAdLoaded: (_) {
          debugPrint('[NativeAd] ($placement) loaded');
          state.value = AdMobNativeAdState.loaded;
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint(
            '[NativeAd] ($placement) failed to load: ${error.message} (code ${error.code})',
          );
          ad.dispose();
          if (_nativeAd == ad) _nativeAd = null;
          state.value = AdMobNativeAdState.failed;
        },
        onAdImpression: (_) => onImpression?.call(this),
        onAdClicked: (_) => onAdClicked?.call(this),
        onPaidEvent: (ad, valueMicros, precision, currencyCode) {
          onRevenuePaid?.call(
            this,
            ad.responseInfo?.loadedAdapterResponseInfo?.adSourceName ??
                'AdMob',
            valueMicros / 1000000,
          );
        },
      ),
    );
    _nativeAd = ad;
    ad.load();
  }

  /// Releases the ad once its screen is done with it
  void destroy() {
    state.value = AdMobNativeAdState.idle;
    _nativeAd?.dispose();
    _nativeAd = null;
  }
}

class AdMobNativeAdView extends StatelessWidget {
  const AdMobNativeAdView({super.key, required this.ad});

  final AdMobNativeAd ad;

  @override
  Widget build(BuildContext context) {
    final native = ad.nativeAd;
    if (!Platform.isIOS || native == null) return const SizedBox.shrink();
    return ValueListenableBuilder<AdMobNativeAdState>(
      valueListenable: ad.state,
      builder: (context, state, _) {
        if (state != AdMobNativeAdState.loaded) return const SizedBox.shrink();
        return ClipRRect(
          borderRadius: BorderRadius.circular(kNativeAdCornerRadius),
          child: AdWidget(key: ObjectKey(native), ad: native),
        );
      },
    );
  }
}
