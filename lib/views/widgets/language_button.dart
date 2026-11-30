import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../core/constants/app_assets.dart';
import '../../core/routes/app_routes.dart';

class LanguageButton extends StatelessWidget {
  final double? size;

  const LanguageButton({super.key, this.size});

  void _open() {
    if (Get.currentRoute == AppRoutes.languagesSettings ||
        Get.currentRoute == AppRoutes.languageSelection) {
      return;
    }
    Get.toNamed(AppRoutes.languagesSettings);
  }

  /// Globe with language bubbles, in the icon's own colours.
  Widget _icon(double s) {
    return SizedBox(
      width: s,
      height: s,
      child: Center(
        child: Image.asset(
          AppAssets.languageIcon,
          // The icon fills its canvas, so keep it a bit inside the tap area.
          width: s * 0.7,
          height: s * 0.7,
          fit: BoxFit.contain,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = size ?? 40.w;
    return Semantics(
      button: true,
      label: 'language'.tr,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _open,
        child: _icon(s),
      ),
    );
  }
}
