import '../../data/services/remote_config_service.dart';

import 'dart:io';

import 'package:applovin_max/applovin_max.dart';
import 'package:bmi_calculator/core/constants/app_strings.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../controllers/app_controller.dart';
import '../../controllers/profile_controller.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/open_url.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/share_helper.dart';
import '../widgets/app_background.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/custom_card.dart';
import '../widgets/custom_loader.dart';
import '../widgets/mandatory_label.dart';
import '../../core/theme/app_palette.dart';
import '../../core/utils/rtl.dart';

class ProfileScreen extends StatelessWidget {
  /// False when shown as a bottom-nav tab, which has nothing to go back to.
  final bool showBackButton;

  const ProfileScreen({super.key, this.showBackButton = true});

  void _openRateUsDialog(BuildContext context) {
    openUrl(AppStrings.rateUsUrl);
  }

  void sendFeedback() {
    const String email = AppStrings.feedbackEmail;
    final String subject = 'bmi_calculator_feedback'.tr;
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: email,
      query: 'subject=$subject',
    );
    openUrl(emailLaunchUri.toString());
  }

  Future<void> shareApp([BuildContext? context]) async {
    const storeUrl = AppStrings.playStoreUrl;
    await ShareHelper.shareText(
      '${'check_out_this_bmi_calculator_app'.tr}\n\n$storeUrl',
      subject: 'app_name'.tr,
      context: context,
    );
  }

  void _showEditProfileBottomSheet(
    BuildContext context,
    ProfileController controller,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _EditProfileBottomSheet(controller: controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ProfileController controller = Get.find<ProfileController>();
    return Stack(
      children: [
        _buildPage(context),
        Obx(
          () => controller.isUploading.value
              ? LoaderOverlay(message: 'uploading_photo'.tr)
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildPage(BuildContext context) {
    final AppController appController = Get.find<AppController>();
    final ProfileController profileController = Get.find<ProfileController>();

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: CustomAppBar(
          title: 'profile'.tr,
          showBackButton: showBackButton,
        ),
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 8.h),
            child: _pageScroll(
              context,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // User Info Card
                  Obx(() {
                    final name =
                        profileController.userProfile.value.displayName;
                    final displayName = name.isNotEmpty
                        ? name
                        : 'guest_user'.tr;
                    final tagline = name.isNotEmpty
                        ? 'manage_your_health_profile'.tr
                        : 'start_your_health_journey_by_adding'.tr;

                    return CustomCard(
                      // CustomCard scales this itself.
                      borderRadius: 20,
                      padding: EdgeInsets.all(16.w),
                      child: Row(
                        children: [
                          // Avatar with edit icon badge
                          GestureDetector(
                            onTap: () => profileController.isUploading.value
                                ? null
                                : profileController.pickProfileImage(),
                            child: Obx(() {
                              final imgPath =
                                  profileController.profileImagePath.value;
                              final uploading =
                                  profileController.isUploading.value;
                              return Stack(
                                children: [
                                  Container(
                                    width: 56.w,
                                    height: 56.w,
                                    decoration: ShapeDecoration(
                                      color: const Color(0xFF33D2AB)
                                          .withValues(alpha: 0.21),
                                      shape: OvalBorder(),
                                    ),
                                    child: imgPath != null
                                        ? ClipOval(
                                            child: Image.file(
                                              File(imgPath),
                                              width: 56.w,
                                              height: 56.w,
                                              fit: BoxFit.cover,
                                            ),
                                          )
                                        : Icon(
                                            CupertinoIcons.person,
                                            color: const Color(0xFF33D2AB),
                                            size: 28.sp,
                                          ),
                                  ),
                                  // Loading overlay
                                  if (uploading)
                                    Positioned.fill(
                                      child: Container(
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.black.withValues(
                                            alpha: 0.35,
                                          ),
                                        ),
                                        child: Center(
                                          child: CupertinoActivityIndicator(
                                            color: Colors.white,
                                            radius: 10.r,
                                          ),
                                        ),
                                      ),
                                    ),
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: Container(
                                      width: 23.w,
                                      height: 23.w,
                                      decoration: ShapeDecoration(
                                        color: const Color(0xFF33D2AB)
                                            .withValues(alpha: 0.8),
                                        shape: OvalBorder(
                                          side: BorderSide(
                                            width: 1,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.camera_alt_outlined,
                                        color: Colors.white,
                                        size: 10.sp,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }),
                          ),
                          SizedBox(width: 14.w),

                          // Name and Tagline
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _showEditProfileBottomSheet(
                                context,
                                profileController,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: AppPalette.textPrimary,
                                          fontSize: 16.sp,
                                          fontFamily: 'Inter',
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      SizedBox(width: 10.w),
                                      // Edit Profile Pill
                                      GestureDetector(
                                        onTap: () =>
                                            _showEditProfileBottomSheet(
                                              context,
                                              profileController,
                                            ),
                                        child: Container(
                                          width: 24.w,
                                          height: 24.h,
                                          decoration: ShapeDecoration(
                                            color: const Color(0xFF33D2AB)
                                                .withValues(alpha: 0.2),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(30),
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.edit_outlined,
                                            size: 14.sp,
                                            color: const Color(0xFF33D2AB)
                                                .withValues(alpha: 0.82),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 2.h),
                                  Text(
                                    tagline,
                                    style: TextStyle(
                                      color: AppPalette.textPrimary.withValues(
                                        alpha: 0.82,
                                      ),
                                      fontSize: 11.sp,
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  Obx(() {
                    if (appController.isPremium.value) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: EdgeInsets.only(top: 10.h),
                      child: GestureDetector(
                        onTap: () => Get.toNamed(AppRoutes.paywall),
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20.r),
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF064E3B),
                                Color(0xFF0B8F6F),
                                Color(0xFF2FD1A6),
                              ],
                              stops: [0.0, 0.55, 1.0],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF09B389)
                                    .withValues(alpha: 0.35),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20.r),
                            child: Stack(
                              children: [
                                // Soft decorative glows.
                                Positioned(
                                  right: -30.w,
                                  top: -40.h,
                                  child: Container(
                                    width: 130.w,
                                    height: 130.w,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white.withValues(
                                        alpha: 0.10,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: -24.w,
                                  bottom: -46.h,
                                  child: Container(
                                    width: 110.w,
                                    height: 110.w,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(0xFFFFD54F)
                                          .withValues(alpha: 0.14),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.all(16.w),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 56.w,
                                        height: 56.w,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.white.withValues(
                                            alpha: 0.18,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFFFE082),
                                            width: 1.4,
                                          ),
                                        ),
                                        padding: EdgeInsets.all(11.w),
                                        child: Image.asset(
                                          AppAssets.premiumCrown,
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                      SizedBox(width: 14.w),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'unlock_premium'.tr,
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 15.sp,
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            SizedBox(height: 3.h),
                                            Text(
                                              'get_advanced_insights_reports_more_2'
                                                  .tr,
                                              style: TextStyle(
                                                color: Colors.white.withValues(
                                                  alpha: 0.88,
                                                ),
                                                fontSize: 10.5.sp,
                                                height: 1.25,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(width: 8.w),
                                      Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            20.r,
                                          ),
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFFFFE27A),
                                              Color(0xFFFFB300),
                                            ],
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: const Color(0xFFFFB300)
                                                  .withValues(alpha: 0.45),
                                              blurRadius: 10,
                                              offset: const Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        child: ElevatedButton(
                                          onPressed: () =>
                                              Get.toNamed(AppRoutes.paywall),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.transparent,
                                            shadowColor: Colors.transparent,
                                            foregroundColor: const Color(
                                              0xFF5A3A00,
                                            ),
                                            elevation: 0,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(20.r),
                                            ),
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 14.w,
                                              vertical: 9.h,
                                            ),
                                          ),
                                          // Caps the pill so long translations
                                          // shrink rather than crush the title.
                                          child: ConstrainedBox(
                                            constraints: BoxConstraints(
                                              maxWidth: 96.w,
                                            ),
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                'go_premium'.tr,
                                                style: TextStyle(
                                                  fontSize: 11.sp,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                                maxLines: 1,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),

                  SizedBox(height: 10.h),
                  // Account List Card
                  // Wraps its rows (they keep a natural height whether or not the
                  // premium card is above); scrolls only if the screen is short.
                  _fillUnlessShort(
                    context,
                    Container(
                      width: double.infinity,
                      decoration: ShapeDecoration(
                        color: AppPalette.surface,
                        shape: RoundedRectangleBorder(
                          side: BorderSide(
                            width: 0.25,
                            color: const Color(0xFF33D2AB),
                          ),
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        shadows: [
                          BoxShadow(
                            color: const Color(0x3A33D2AB),
                            blurRadius: 6.80,
                            offset: Offset(0, 4),
                            spreadRadius: 0,
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(8.0.r),
                        child: isShortPhone(context)
                            ? _accountRows(context)
                            : SingleChildScrollView(
                                physics: const ClampingScrollPhysics(),
                                child: _accountRows(context),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pageScroll(BuildContext context, Widget page) => isShortPhone(context)
      ? SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: page,
        )
      : page;

  Widget _fillUnlessShort(BuildContext context, Widget card) =>
      isShortPhone(context) ? card : Flexible(child: card);

  Widget _accountRows(BuildContext context) {
    return Column(
      children: [
        // Language
        _buildAccountRow(
          icon: CupertinoIcons.globe,
          title: 'language'.tr,
          subtitle: 'select_your_app_language'.tr,
          onTap: () => Get.toNamed(AppRoutes.languagesSettings),
        ),
        Divider(height: 1, color: AppPalette.surfaceMuted),

        // Rate Us
        _buildAccountRow(
          icon: Icons.star_outline_rounded,
          title: 'rate_us'.tr,
          subtitle: 'rate_your_experience_with_us'.tr,
          onTap: () => _openRateUsDialog(context),
        ),
        Divider(height: 1, color: AppPalette.surfaceMuted),

        // Privacy Policy
        _buildAccountRow(
          icon: Icons.shield_outlined,
          title: 'privacy_policy'.tr,
          subtitle: 'read_our_privacy_policy'.tr,
          onTap: () => openUrl(AppStrings.privacyPolicyUrl),
        ),
        Divider(height: 1, color: AppPalette.surfaceMuted),

        // Terms of Use
        _buildAccountRow(
          icon: Icons.description_outlined,
          title: 'terms_of_use'.tr,
          subtitle: 'read_our_terms_and_conditions'.tr,
          onTap: () => openUrl(AppStrings.termsUrl),
        ),
        Divider(height: 1, color: AppPalette.surfaceMuted),

        // Feedback
        _buildAccountRow(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'feedback'.tr,
          subtitle: 'send_us_your_suggestions_ideas'.tr,
          onTap: () => sendFeedback(),
        ),
        Divider(height: 1, color: AppPalette.surfaceMuted),

        // Share App. The row's own context: on iPad the share sheet opens
        // as a popover pointing at it.
        Builder(
          builder: (rowContext) => _buildAccountRow(
            icon: CupertinoIcons.share,
            title: 'share_app'.tr,
            subtitle: 'share_this_app_with_friends_family'.tr,
            onTap: () => shareApp(rowContext),
          ),
        ),

        Obx(() {
          if (!RemoteConfigService.to.model.value.isAdsDebuggerEnabled) {
            return const SizedBox.shrink();
          }
          return _buildAccountRow(
            icon: CupertinoIcons.info,
            title: 'Show Debuger'.tr,
            subtitle: 'App Lovin Ads Debuger'.tr,
            onTap: () => AppLovinMAX.showMediationDebugger(),
          );
        }),
      ],
    );
  }

  Widget _buildAccountRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12.h),
        color: Colors.transparent,
        child: Row(
          children: [
            Container(
              width: 38.w,
              height: 38.w,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: const Color(0xFF33D2AB).withValues(alpha: 0.15),
                shape: OvalBorder(),
              ),
              child: Icon(icon, color: const Color(0xFF33D2AB), size: 18.sp),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: AppPalette.textPrimary,
                      fontSize: 12.sp,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 1.h),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AppPalette.textPrimary,
                      fontSize: 11.sp,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            // CupertinoIcons don't mirror on their own.
            MirrorOnRtl(
              child: Icon(
                CupertinoIcons.chevron_right,
                size: 14.sp,
                color: AppPalette.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditProfileBottomSheet extends StatefulWidget {
  final ProfileController controller;

  const _EditProfileBottomSheet({required this.controller});

  @override
  State<_EditProfileBottomSheet> createState() =>
      _EditProfileBottomSheetState();
}

class _EditProfileBottomSheetState extends State<_EditProfileBottomSheet> {
  late final TextEditingController _textController;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(
      text: widget.controller.userProfile.value.displayName,
    );
    _focusNode = FocusNode();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    final newName = _textController.text.trim();
    if (newName.isEmpty) {
      _focusNode.unfocus();
      return;
    }
    _focusNode.unfocus();
    await widget.controller.updateName(newName);
    if (mounted) Navigator.pop(context);
    Get.snackbar(
      'success'.tr,
      'profile_updated_for'.trParams({'name': newName}),
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF10B981),
      colorText: Colors.white,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isNameValid = _textController.text.trim().isNotEmpty;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => _focusNode.unfocus(),
      child: Container(
        decoration: BoxDecoration(
          color: AppPalette.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        padding: EdgeInsets.only(
          left: 20.w,
          right: 20.w,
          top: 14.h,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24.h,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppPalette.border,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            MandatoryLabel(
              text: 'edit_profile_name'.tr,
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w700,
                fontFamily: 'Instrument Sans',
                color: AppColors.textDark,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              'enter_your_name_to_personalize_your'.tr,
              style: TextStyle(fontSize: 12.sp, color: AppColors.textLight),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 16.h),
            Container(
              width: double.infinity,
              height: 51.h,
              decoration: ShapeDecoration(
                color: AppPalette.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13.r),
                ),
                shadows: [
                  BoxShadow(
                    color: const Color(0x3A33D2AB),
                    blurRadius: 6.80,
                    offset: const Offset(0, 4),
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.all(8.0.r),
                child: Center(
                  child: TextField(
                    controller: _textController,
                    focusNode: _focusNode,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    inputFormatters: [LengthLimitingTextInputFormatter(20)],
                    textInputAction: TextInputAction.done,
                    onTapOutside: (_) => _focusNode.unfocus(),
                    onSubmitted: (_) => _saveName(),
                    onChanged: (_) => setState(() {}),
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                    decoration: InputDecoration(
                      hintText: 'enter_your_name'.tr,
                      hintStyle: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textLight,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      side: BorderSide(color: AppPalette.mintBorder),
                    ),
                    onPressed: () {
                      _focusNode.unfocus();
                      Navigator.pop(context);
                    },
                    child: Text(
                      'cancel'.tr,
                      style: TextStyle(
                        color: AppColors.textLight,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.sp,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF09B389),
                      disabledBackgroundColor: const Color(0xFF09B389)
                          .withValues(alpha: 0.35),
                      disabledForegroundColor: Colors.white.withValues(
                        alpha: 0.6,
                      ),
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      elevation: 0,
                    ),
                    onPressed: isNameValid ? _saveName : null,
                    child: Text(
                      'save'.tr,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.sp,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
