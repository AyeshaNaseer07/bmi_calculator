import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/services/logger_service.dart';
import '../../views/widgets/ads/app_open_ad_manager.dart';

abstract class ShareHelper {
  static Future<void> shareText(
    String text, {
    String? subject,
    BuildContext? context,
  }) async {
    try {
      AppOpenAdManager.instance.skipNextResume();
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          subject: subject,
          sharePositionOrigin: _originFor(context),
        ),
      );
    } catch (e) {
      AppLogger.e('Share failed', e);
      Get.snackbar(
        'share_error'.tr,
        'could_not_open_share'.trParams({'error': '$e'}),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
    }
  }

  /// Where the iPad share popover points: the tapped widget, or a point in the
  /// middle of the screen when that can't be worked out. A rect as big as the
  /// screen (a whole page's context) is narrowed to its centre.
  static Rect? _originFor(BuildContext? context) {
    final ctx = context ?? Get.context;
    if (ctx == null) return null;
    final screen = MediaQuery.maybeSizeOf(ctx);

    final box = ctx.findRenderObject();
    if (box is RenderBox && box.attached && box.hasSize && !box.size.isEmpty) {
      final rect = box.localToGlobal(Offset.zero) & box.size;
      final wholeScreen =
          screen != null &&
          rect.width > screen.width * 0.8 &&
          rect.height > screen.height * 0.5;
      return wholeScreen
          ? Rect.fromCenter(center: rect.center, width: 2, height: 2)
          : rect;
    }

    return screen == null
        ? null
        : Rect.fromCenter(
            center: Offset(screen.width / 2, screen.height / 2),
            width: 2,
            height: 2,
          );
  }
}
