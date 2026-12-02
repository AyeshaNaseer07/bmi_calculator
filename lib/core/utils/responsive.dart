import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

const double kPhoneDesignWidth = 375;

bool isTablet(BuildContext context) =>
    MediaQuery.sizeOf(context).shortestSide >= 600;

EdgeInsets phoneWidthDialogInset(BuildContext context, double inset) {
  final double screenWidth = MediaQuery.sizeOf(context).width;
  final double dialogWidth = kPhoneDesignWidth.w - 2 * inset;
  return EdgeInsets.symmetric(
    horizontal: math.max(inset, (screenWidth - dialogWidth) / 2),
  );
}

/// Screen height the layouts are designed around (iPhone X / 12 mini class).
const double kReferencePhoneHeight = 812;

bool isShortPhone(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.shortestSide < 600 && size.height < 700;
}

/// How much bigger than normal the system font size is set (1.0 = normal).
double textScaleOf(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) / 10;

/// A system font size set well above normal, which makes fixed layouts taller.
bool isLargeText(BuildContext context) => textScaleOf(context) > 1.15;

/// Lays [child] out as on a normal phone and lets it scroll when the screen
/// is short or the system font is large, instead of overflowing.
class ScrollOnShortPhones extends StatelessWidget {
  final Widget child;

  const ScrollOnShortPhones({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final short = isShortPhone(context);
    final largeText = isLargeText(context);
    if (!short && !largeText) return child;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedHeight) return child;
        final shortage = short
            ? kReferencePhoneHeight - MediaQuery.sizeOf(context).height
            : 0.0;
        // Text this much bigger needs about this much more height.
        final textExtra = largeText
            ? constraints.maxHeight * (textScaleOf(context) - 1)
            : 0.0;
        final extra = math.max(shortage, textExtra);
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: SizedBox(height: constraints.maxHeight + extra, child: child),
        );
      },
    );
  }
}
