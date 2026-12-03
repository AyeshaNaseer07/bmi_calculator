import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../core/theme/app_palette.dart';
import '../../core/utils/responsive.dart';
import 'cta_arrow_lottie.dart';

class PremiumFeatureDialog extends StatelessWidget {
  final String message;
  final VoidCallback onUnlock;

  const PremiumFeatureDialog({
    super.key,
    required this.message,
    required this.onUnlock,
  });

  static Future<void> show({
    required String message,
    required VoidCallback onUnlock,
  }) {
    return Get.dialog(
      PremiumFeatureDialog(message: message, onUnlock: onUnlock),
      barrierColor: Colors.black.withValues(alpha: 0.45),
    );
  }

  static const Color _green = Color(0xFF09B389);

  /// Font size of the unlock CTA at its natural (unshrunk) size.
  static double get _ctaBaseSize => 18.sp;

  /// The size the CTA label needs so it fits on one line in [innerWidth]
  /// (the width inside the dialog's horizontal padding).
  static double _ctaFontSize(BuildContext context, double innerWidth) {
    final available = innerWidth - 40.w - 22.sp - 30.w; // button padding+icons
    final painter = TextPainter(
      text: TextSpan(
        text: 'unlock_premium'.tr,
        style: TextStyle(
          fontSize: _ctaBaseSize,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w700,
        ),
      ),
      maxLines: 1,
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
    )..layout();
    if (painter.width <= available || painter.width == 0) return _ctaBaseSize;
    return _ctaBaseSize * available / painter.width;
  }

  static const List<Color> _gradient = [Color(0xFF1BD19E), Color(0xFF0AA37D)];

  @override
  Widget build(BuildContext context) {
    final badge = 84.w;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: phoneWidthDialogInset(context, 30.w),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            margin: EdgeInsets.only(top: badge / 2),
            padding: EdgeInsets.fromLTRB(22.w, badge / 2 + 16.h, 22.w, 10.h),
            decoration: BoxDecoration(
              color: AppPalette.surface,
              borderRadius: BorderRadius.circular(26.r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 24.r,
                  offset: Offset(0, 10.h),
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final ctaSize = _ctaFontSize(context, constraints.maxWidth);
                final shrunk = ctaSize < _ctaBaseSize;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'premium_feature'.tr,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppPalette.textPrimary,
                          fontSize: 21.sp,
                          fontFamily: 'Instrument Sans',
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppPalette.textSecondary,
                        fontSize: 13.5.sp,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w400,
                        height: 1.5,
                      ),
                    ),
                    SizedBox(height: 22.h),
                    _UnlockButton(
                      fontSize: ctaSize,
                      onTap: () {
                        Get.back();
                        onUnlock();
                      },
                    ),
                    SizedBox(height: 4.h),
                    TextButton(
                      onPressed: Get.back,
                      style: TextButton.styleFrom(
                        foregroundColor: AppPalette.textSecondary,
                        padding: EdgeInsets.symmetric(
                          horizontal: 20.w,
                          vertical: 10.h,
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'not_now'.tr,
                          style: TextStyle(
                            // Match the CTA when it had to shrink.
                            fontSize: shrunk ? ctaSize : 16.sp,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          _LockBadge(size: badge),
        ],
      ),
    );
  }
}

mixin _LoopAnimation<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  late final AnimationController loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      loop.stop();
      loop.value = 0;
    } else if (!loop.isAnimating) {
      loop.repeat();
    }
  }

  @override
  void dispose() {
    loop.dispose();
    super.dispose();
  }

  /// 0 → 1 → 0 once per cycle.
  double get pulse => 0.5 - 0.5 * math.cos(loop.value * 2 * math.pi);
}

class _LockBadge extends StatefulWidget {
  final double size;

  const _LockBadge({required this.size});

  @override
  State<_LockBadge> createState() => _LockBadgeState();
}

class _LockBadgeState extends State<_LockBadge>
    with SingleTickerProviderStateMixin, _LoopAnimation {
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: loop,
      builder: (context, _) {
        final t = loop.value;
        final w = (t / 0.25).clamp(0.0, 1.0);
        final angle = math.sin(w * 4 * math.pi) * 0.18 * (1 - w);
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: PremiumFeatureDialog._gradient,
            ),
            border: Border.all(color: AppPalette.surface, width: 5.w),
            boxShadow: [
              BoxShadow(
                color: PremiumFeatureDialog._green.withValues(
                  alpha: 0.3 + 0.25 * pulse,
                ),
                blurRadius: (16 + 12 * pulse).r,
                spreadRadius: 2 * pulse,
                offset: Offset(0, 6.h),
              ),
            ],
          ),
          child: Transform.rotate(
            angle: angle,
            child: Icon(Icons.lock_rounded, color: Colors.white, size: 34.sp),
          ),
        );
      },
    );
  }
}

class _UnlockButton extends StatefulWidget {
  final VoidCallback onTap;
  final double fontSize;

  const _UnlockButton({required this.onTap, required this.fontSize});

  @override
  State<_UnlockButton> createState() => _UnlockButtonState();
}

class _UnlockButtonState extends State<_UnlockButton>
    with SingleTickerProviderStateMixin, _LoopAnimation {
  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(28.r);
    final label = Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          'unlock_premium'.tr,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: widget.fontSize,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w700,
          ),
          maxLines: 1,
          softWrap: false,
        ),
      ),
    );

    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: loop,
        builder: (context, _) {
          final pulse = this.pulse;
          final shine = (loop.value / 0.5).clamp(0.0, 1.0);
          return Transform.scale(
            scale: 1 + 0.03 * pulse,
            child: Container(
              height: 52.h,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: PremiumFeatureDialog._gradient,
                ),
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(
                    color: PremiumFeatureDialog._green.withValues(
                      alpha: 0.15 + 0.1 * pulse,
                    ),
                    blurRadius: (5 + 3 * pulse).r,
                    offset: Offset(0, 2.h),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final bandWidth = width * 0.35;
                    return Stack(
                      children: [
                        if (shine < 1)
                          Positioned(
                            top: 0,
                            bottom: 0,
                            width: bandWidth,
                            left: -bandWidth + (width + bandWidth) * shine,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: const Alignment(-1, -0.4),
                                  end: const Alignment(1, 0.4),
                                  colors: [
                                    Colors.white.withValues(alpha: 0),
                                    Colors.white.withValues(alpha: 0.45),
                                    Colors.white.withValues(alpha: 0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20.w),
                          child: Row(
                            children: [
                              SizedBox(width: 22.sp),
                              Expanded(child: label),
                              // The arrow animates itself (Lottie).
                              CtaArrowLottie(size: 30.w),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
