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

  Widget _icon(double s) {
    return SizedBox(
      width: s,
      height: s,
      child: Center(
        child: Image.asset(
          AppAssets.languageIcon,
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
