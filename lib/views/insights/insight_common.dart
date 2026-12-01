import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';

import '../../data/services/meal_image_finder.dart';
import '../../core/constants/app_assets.dart';
import '../widgets/app_background.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/language_button.dart';
import '../../core/theme/app_palette.dart';

Color get kInk => AppPalette.textPrimary;
const Color kGreen = Color(0xFF09B389);
Color get kGreenDark => const Color(0xFF006B4E);
Color get kMuted => AppPalette.textSecondary;
Color get kMintBorder => const Color(0xFFD5F2E8);
const String kHeadFont = 'Plus Jakarta Sans';

TextStyle headStyle(
  double size, {
  Color? color,
  FontWeight weight = FontWeight.w800,
}) => TextStyle(
  fontSize: size.sp,
  fontFamily: kHeadFont,
  fontWeight: weight,
  color: color ?? kInk,
);

TextStyle bodyStyle(
  double size, {
  Color? color,
  FontWeight weight = FontWeight.w400,
  double? height,
}) => TextStyle(
  fontSize: size.sp,
  fontFamily: 'Inter',
  fontWeight: weight,
  color: color ?? kMuted,
  height: height,
);

class AssetOrPlaceholder extends StatelessWidget {
  final String asset;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;
  final bool circle;
  final IconData icon;

  /// Network photo shown instead of [asset]. A loader shows while it loads;
  /// the asset appears only if it fails.
  final String url;

  /// [url] isn't known yet: show the loader.
  final bool loading;

  const AssetOrPlaceholder({
    super.key,
    required this.asset,
    this.url = '',
    this.loading = false,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.radius = 16,
    this.circle = false,
    this.icon = Icons.restaurant_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final Widget image;
    if (loading) {
      image = _loader();
    } else if (url.isEmpty) {
      image = _asset();
    } else {
      image = _NetworkPhoto(
        url: url,
        width: width,
        height: height,
        fit: fit,
        loader: _loader(),
        fallback: _asset(),
      );
    }
    if (circle) return ClipOval(child: image);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius.r),
      child: image,
    );
  }

  /// The asset, or the placeholder when there is none or it fails.
  Widget _asset() {
    if (asset.isEmpty) return _placeholder();
    return Image.asset(
      asset,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => _placeholder(),
    );
  }

  Widget _placeholder() => _tile(
    Icon(
      icon,
      color: kGreen.withValues(alpha: 0.55),
      size: ((width ?? height ?? 60) * 0.38).clamp(18.0, 60.0),
    ),
  );

  Widget _loader() => _tile(
    SizedBox(
      width: 24.w,
      height: 24.w,
      child: const CircularProgressIndicator(
        strokeWidth: 2.5,
        color: AppColors.primaryTeal,
      ),
    ),
  );

  Widget _tile(Widget child) => Container(
    width: width,
    height: height,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFEAF9F3), Color(0xFFCDEFE2)],
      ),
    ),
    child: child,
  );
}

/// [loader] until the photo is decoded, [fallback] if it fails or takes too
/// long. Whichever shows first stays, so the picture never swaps.
class _NetworkPhoto extends StatefulWidget {
  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget loader;
  final Widget fallback;

  const _NetworkPhoto({
    required this.url,
    required this.width,
    required this.height,
    required this.fit,
    required this.loader,
    required this.fallback,
  });

  @override
  State<_NetworkPhoto> createState() => _NetworkPhotoState();
}

class _NetworkPhotoState extends State<_NetworkPhoto> {
  /// A stalled download never reports an error, so stop waiting after this.
  static const Duration _patience = Duration(seconds: 20);

  Timer? _timer;
  bool _gaveUp = false;

  @override
  void initState() {
    super.initState();
    _wait();
  }

  @override
  void didUpdateWidget(covariant _NetworkPhoto old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) _wait();
  }

  void _wait() {
    _timer?.cancel();
    _gaveUp = false;
    _timer = Timer(_patience, () => setState(() => _gaveUp = true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_gaveUp) return widget.fallback;
    final width = widget.width;
    return Image.network(
      widget.url,
      // Wikimedia serves photos only to clients that name themselves.
      headers: MealImageFinder.headers,
      width: width,
      height: widget.height,
      fit: widget.fit,
      // Decode at display size, not the photo's full 1024px.
      cacheWidth: width == null
          ? 640
          : (width * MediaQuery.devicePixelRatioOf(context)).round(),
      frameBuilder: (_, child, frame, sync) {
        if (!sync && frame == null) return widget.loader;
        _timer?.cancel();
        return child;
      },
      errorBuilder: (_, _, _) {
        _timer?.cancel();
        return widget.fallback;
      },
    );
  }
}

/// Back button + centred title, used by all the tip screens.
class InsightHeader extends StatelessWidget {
  final String title;
  final IconData? titleIcon;
  final Widget? trailing;

  const InsightHeader({
    super.key,
    required this.title,
    this.titleIcon,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final trailingWidget = trailing ?? const LanguageButton();
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 10.h),
      child: SizedBox(
        height: 44.h,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Get.back(),
                child: const AppBackIcon(),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 48.w),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (titleIcon != null) ...[
                      Icon(titleIcon, color: kGreen, size: 26.sp),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      title,
                      style: TextStyle(
                        color: AppPalette.textPrimary,
                        fontSize: 26.sp,
                        fontFamily: 'Plus Jakarta Sans',
                        fontWeight: FontWeight.w700,
                        height: 1.08,
                        letterSpacing: -0.55,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: trailingWidget,
            ),
          ],
        ),
      ),
    );
  }
}

/// Page frame: app background, header, scrollable body.
class InsightScaffold extends StatelessWidget {
  final String title;
  final IconData? titleIcon;
  final Widget body;
  final Widget? bottom;
  final Widget? trailing;
  final bool scroll;

  const InsightScaffold({
    super.key,
    required this.title,
    required this.body,
    this.titleIcon,
    this.bottom,
    this.trailing,
    this.scroll = true,
  });

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              InsightHeader(
                title: title,
                titleIcon: titleIcon,
                trailing: trailing,
              ),
              Expanded(
                child: scroll
                    ? SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 20.h),
                        child: body,
                      )
                    : Padding(
                        padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 16.h),
                        child: body,
                      ),
              ),
              if (bottom != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 16.h),
                  child: bottom,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: 6.h, bottom: 10.h),
    child: Text(text, style: headStyle(17, weight: FontWeight.w700)),
  );
}

class PrecautionCard extends StatelessWidget {
  final String lead;
  final String body;

  const PrecautionCard({super.key, required this.lead, required this.body});

  static Color get _amber => const Color(0xFFD97706);

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'precaution'.tr,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: still ? 1 : 0, end: 1),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, t, child) {
          // Shield ring peaks mid-way, then settles back to none.
          final pulse = (1 - (2 * t - 1).abs()).clamp(0.0, 1.0);
          return Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, 8.h * (1 - t)),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 12.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8EB),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: const Color(0xFFFDE7C1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 30.w,
                          height: 30.w,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEEBC8),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: _amber.withValues(alpha: 0.35 * pulse),
                                blurRadius: 12 * pulse,
                                spreadRadius: 2 * pulse,
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.health_and_safety_outlined,
                            size: 20.sp,
                            color: _amber,
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Flexible(
                          child: Text(
                            'precaution_caps'.tr,
                            style: bodyStyle(
                              16,
                              color: const Color(0xFFB45309),
                              weight: FontWeight.w800,
                            ).copyWith(letterSpacing: 0.3),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 5.h),
                    Text(
                      lead,
                      style: bodyStyle(
                        12.5,
                        color: kInk,
                        weight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      body,
                      style: bodyStyle(
                        12,
                        color: AppPalette.textSecondary,
                        weight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class TipBanner extends StatelessWidget {
  final String text;

  const TipBanner({super.key, required this.text});

  static Color get _ink => const Color(0xFF065F46);

  /// Splits "Lead: rest" when the lead is short enough to be a label.
  (String?, String) get _parts {
    final i = text.indexOf(': ');
    if (i > 0 && i <= 24) {
      return (text.substring(0, i + 1), text.substring(i + 2));
    }
    return (null, text);
  }

  @override
  Widget build(BuildContext context) {
    final (lead, body) = _parts;
    final style = bodyStyle(
      13,
      color: _ink,
      weight: FontWeight.w500,
      height: 1.35,
    );
    final still = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      label: 'tip'.tr,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: still ? 1 : 0, end: 1),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, t, child) {
          // Bulb glow peaks mid-way, then settles back to none.
          final glow = (1 - (2 * t - 1).abs()).clamp(0.0, 1.0);
          return Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, 8.h * (1 - t)),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9FBF3),
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: const Color(0xFFBFEBDA)),
                ),
                child: Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: kGreen.withValues(alpha: 0.45 * glow),
                            blurRadius: 14 * glow,
                            spreadRadius: 2 * glow,
                          ),
                        ],
                      ),
                      child: Image.asset(
                        AppAssets.tipBulbIcon,
                        width: 30.w,
                        height: 30.w,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(child: child!),
                  ],
                ),
              ),
            ),
          );
        },
        child: Text.rich(
          TextSpan(
            children: [
              if (lead != null)
                TextSpan(
                  text: '$lead ',
                  style: style.copyWith(fontWeight: FontWeight.w700),
                ),
              TextSpan(text: body),
            ],
          ),
          style: style,
        ),
      ),
    );
  }
}

class GradientActionButton extends StatelessWidget {
  final String text;
  final IconData? leading;
  final IconData? trailing;

  /// Null disables the button: faded, without its shadow.
  final VoidCallback? onTap;

  const GradientActionButton({
    super.key,
    required this.text,
    required this.onTap,
    this.leading,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52.h,
        width: double.infinity,
        decoration: BoxDecoration(
          // The app-wide CTA colours (teal → blue), faded when disabled.
          gradient: LinearGradient(
            begin: AppColors.ctaGradient.begin,
            end: AppColors.ctaGradient.end,
            colors: [
              for (final c in AppColors.ctaGradient.colors)
                c.withValues(alpha: enabled ? 1 : 0.45),
            ],
          ),
          borderRadius: BorderRadius.circular(28.r),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: const Color(0x4D09B389),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (leading != null) ...[
              Icon(leading, color: Colors.white, size: 20.sp),
              SizedBox(width: 8.w),
            ],
            Text(
              text,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16.sp,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w600,
              ),
            ),
            if (trailing != null) ...[
              SizedBox(width: 8.w),
              Icon(trailing, color: Colors.white, size: 20.sp),
            ],
          ],
        ),
      ),
    );
  }
}

/// Progress / insights chart icon resembling vertical bars with an upward trend line.
class ProgressChartIcon extends StatelessWidget {
  final double size;
  final Color? color;

  const ProgressChartIcon({super.key, this.size = 20, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? kGreenDark;
    return SizedBox(
      width: size,
      height: size * 0.78,
      child: CustomPaint(painter: _ProgressChartIconPainter(color: c)),
    );
  }
}

class _ProgressChartIconPainter extends CustomPainter {
  final Color color;

  const _ProgressChartIconPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Upward trend line
    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.10).clamp(1.8, 2.8)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(w * 0.12, h * 0.58)
      ..lineTo(w * 0.40, h * 0.22)
      ..lineTo(w * 0.58, h * 0.38)
      ..lineTo(w * 0.88, h * 0.06);

    canvas.drawPath(path, linePaint);

    // 4 vertical bars
    final barPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.09).clamp(1.8, 2.6)
      ..strokeCap = StrokeCap.round;

    final bottomY = h * 0.94;
    final bars = [
      (w * 0.20, h * 0.74),
      (w * 0.38, h * 0.58),
      (w * 0.56, h * 0.52),
      (w * 0.74, h * 0.46),
    ];

    for (final bar in bars) {
      canvas.drawLine(
        Offset(bar.$1, bar.$2),
        Offset(bar.$1, bottomY),
        barPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ProgressChartIconPainter oldDelegate) =>
      oldDelegate.color != color;
}
