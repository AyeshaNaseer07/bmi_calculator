import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';

import '../../controllers/bmi_controller.dart';
import '../../core/constants/app_assets.dart';
import '../../core/routes/app_routes.dart';
import '../../data/models/user_profile_model.dart';
import '../../data/services/bmi_service.dart';
import '../main/main_navigation_screen.dart';
import '../widgets/ads/interstitial_ad_manager.dart';
import '../widgets/app_background.dart';
import '../widgets/bordered_slider_thumb_shape.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/custom_card.dart';
import '../widgets/animated_cta_button.dart';
import '../widgets/custom_gradient_button.dart';
import '../widgets/mandatory_label.dart';
import 'dialogs/calculating_dialog.dart';
import 'widgets/inline_value_field.dart';
import '../widgets/number_keypad.dart';
import '../../core/theme/app_palette.dart';
import '../../core/constants/app_colors.dart';

class BMICalculatorScreen extends StatefulWidget {
  const BMICalculatorScreen({super.key});

  @override
  State<BMICalculatorScreen> createState() => _BMICalculatorScreenState();
}

class _BMICalculatorScreenState extends State<BMICalculatorScreen> {
  @override
  void initState() {
    super.initState();
    InterstitialAdManager.instance.load(InterstitialPlacement.calculator);
  }

  DateTime _lastWarn = DateTime.fromMillisecondsSinceEpoch(0);

  void _warnRange(String field, String min, String max) {
    final now = DateTime.now();
    if (now.difference(_lastWarn).inMilliseconds < 600) return;
    _lastWarn = now;
    Get.closeAllSnackbars();
    Get.snackbar(
      'warning'.tr,
      'value_out_of_range'.trParams({'field': field, 'min': min, 'max': max}),
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFFFFF1F1),
      colorText: AppPalette.textPrimary,
      borderColor: AppColors.error.withValues(alpha: 0.35),
      borderWidth: 1,
      borderRadius: 14.r,
      margin: EdgeInsets.fromLTRB(18.w, 0, 18.w, 18.h),
      icon: const Icon(Icons.error_outline_rounded, color: AppColors.error),
      shouldIconPulse: false,
      boxShadows: const [],
      duration: const Duration(seconds: 3),
    );
  }

  void _warnHeight() {
    final isCm = Get.find<BMIController>().isCm.value;
    _warnRange(
      'height'.tr,
      isCm
          ? '${BMIController.minHeightCm.round()} ${'unit_cm'.tr}'
          : '3 ${'unit_ft'.tr} 11 ${'unit_in'.tr}',
      isCm
          ? '${BMIController.maxHeightCm.round()} ${'unit_cm'.tr}'
          : '7 ${'unit_ft'.tr} 3 ${'unit_in'.tr}',
    );
  }

  void _warnWeight() {
    final isKg = Get.find<BMIController>().isKg.value;
    _warnRange(
      'weight'.tr,
      isKg ? '30 ${'unit_kg'.tr}' : '66.1 ${'unit_lb'.tr}',
      isKg ? '130 ${'unit_kg'.tr}' : '286.6 ${'unit_lb'.tr}',
    );
  }

  void _onCalculate(BMIController controller) async {
    // Show Calculating Animation popup
    Get.dialog(const CalculatingDialog(), barrierDismissible: false);

    await Future.delayed(const Duration(milliseconds: 1600));
    await controller.calculateAndSave();
    Get.back(); // close dialog
    InterstitialAdManager.instance.show(
      InterstitialPlacement.calculator,
      onDone: () => Get.offAll(
        () => const MainNavigationScreen(),
        routeName: AppRoutes.home,
        transition: Transition.noTransition,
        duration: Duration.zero,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final BMIController controller = Get.find<BMIController>();

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: CustomAppBar(title: 'app_name'.tr),
        // Number keypad for the value fields (iOS), shown while editing.
        bottomNavigationBar: const NumberKeypadHost(),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Fixed Header: Subtitle & Background Illustration (Non-scrollable)
            SizedBox(
              width: double.infinity,
              height: 116.h,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  PositionedDirectional(
                    top: -20.h,
                    end: 0,
                    child: Image.asset(
                      AppAssets.bmiCalIcon,
                      height: 160.h,
                      fit: BoxFit.contain,
                      alignment: AlignmentDirectional.topEnd,
                    ),
                  ),

                  // Subtitle
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: 30.h),
                        SizedBox(
                          width: 193.w,
                          child: Text(
                            'make_sure_to_enter_accurate_details'.tr,
                            style: TextStyle(
                              color: const Color(0xFF6F6F6F),
                              fontSize: 14.sp,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w500,
                              height: 1.38,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 14.h),

            // Scrollable Content (Starting from Gender container)
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.only(left: 18.w, right: 18.w, bottom: 24.h),
                child: Obx(() {
                  final isMale = controller.selectedGender.value == Gender.male;
                  final isFemale =
                      controller.selectedGender.value == Gender.female;
                  final age = controller.age.value;
                  final heightCm = controller.heightCm.value;
                  final weightKg = controller.weightKg.value;
                  final isCm = controller.isCm.value;
                  final isKg = controller.isKg.value;

                  final hasHeight = controller.hasHeight;
                  final hasWeight = controller.hasWeight;
                  final (curFt, curIn) = BMIService.cmToFeetAndInches(heightCm);

                  // Slider min/max range labels based on selected units
                  final (minFt, minInches) = BMIService.cmToFeetAndInches(
                    BMIController.minHeightCm,
                  );
                  final (maxFt, maxInches) = BMIService.cmToFeetAndInches(
                    BMIController.maxHeightCm,
                  );
                  final minHeightText = isCm
                      ? '${BMIController.minHeightCm.round()} ${'unit_cm'.tr}'
                      : '$minFt ${'unit_ft'.tr} $minInches ${'unit_in'.tr}';
                  final maxHeightText = isCm
                      ? '${BMIController.maxHeightCm.round()} ${'unit_cm'.tr}'
                      : '$maxFt ${'unit_ft'.tr} $maxInches ${'unit_in'.tr}';

                  final minWeightText = isKg
                      ? '30 ${'unit_kg'.tr}'
                      : '${BMIService.kgToLbs(BMIController.minWeightKg).toStringAsFixed(1)} ${'unit_lb'.tr}';
                  final maxWeightText = isKg
                      ? '130 ${'unit_kg'.tr}'
                      : '${BMIService.kgToLbs(BMIController.maxWeightKg).toStringAsFixed(1)} ${'unit_lb'.tr}';

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildGenderCard(
                              asset: AppAssets.homeMale,
                              label: 'male'.tr,
                              isSelected: isMale,
                              onTap: () => controller.setGender(Gender.male),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: _buildGenderCard(
                              asset: AppAssets.homeFemale,
                              label: 'female'.tr,
                              isSelected: isFemale,
                              onTap: () => controller.setGender(Gender.female),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12.h),

                      // Age, edited the same way as height and weight.
                      CustomCard(
                        padding: EdgeInsets.all(14.w),
                        borderRadius: 18.r,
                        child: Column(
                          children: [
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: MandatoryLabel(
                                text: 'age'.tr,
                                style: TextStyle(
                                  color: AppPalette.textPrimary,
                                  fontSize: 15.sp,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            SizedBox(height: 10.h),
                            InlineValueField(
                              key: const ValueKey('age'),
                              value: controller.hasAge ? age.toDouble() : null,
                              unit: 'yr'.tr,
                              min: BMIController.minAge.toDouble(),
                              max: BMIController.maxAge.toDouble(),
                              width: 70,
                              showEdit: true,
                              onChanged: (v) => controller.setAge(v.round()),
                              onCommitted: (v) => controller.setAge(v.round()),
                              onOutOfRange: () => _warnRange(
                                'age'.tr,
                                '${BMIController.minAge}',
                                '${BMIController.maxAge}',
                              ),
                            ),
                            SizedBox(height: 4.h),
                            SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                activeTrackColor: const Color(0xFF2EC4B6),
                                inactiveTrackColor: AppPalette.border,
                                thumbColor: Colors.white,
                                thumbShape: BorderedRoundSliderThumbShape(
                                  enabledThumbRadius: 10.r,
                                  borderWidth: 2.5.w,
                                  borderColor: const Color(0xFF08B289),
                                  elevation: 2,
                                ),
                                overlayColor: const Color(0xFF08B289)
                                    .withValues(alpha: 0.12),
                                overlayShape: RoundSliderOverlayShape(
                                  overlayRadius: 18.r,
                                ),
                                trackHeight: 6.h,
                              ),
                              child: Slider(
                                value: controller.hasAge
                                    ? age.toDouble().clamp(
                                        BMIController.minAge.toDouble(),
                                        BMIController.maxAge.toDouble(),
                                      )
                                    : BMIController.minAge.toDouble(),
                                min: BMIController.minAge.toDouble(),
                                max: BMIController.maxAge.toDouble(),
                                onChanged: (val) =>
                                    controller.setAge(val.round()),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8.w),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'age_yr'.trParams({
                                        'age': '${BMIController.minAge}',
                                      }),
                                      style: TextStyle(
                                        color: AppPalette.textSecondary,
                                        fontSize: 12.sp,
                                        fontFamily: 'Inter',
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Flexible(
                                    child: Text(
                                      'age_yr'.trParams({
                                        'age': '${BMIController.maxAge}',
                                      }),
                                      style: TextStyle(
                                        color: AppPalette.textSecondary,
                                        fontSize: 12.sp,
                                        fontFamily: 'Inter',
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 12.h),

                      // Card 3: Height Slider
                      CustomCard(
                        padding: EdgeInsets.all(14.w),
                        borderRadius: 18.r,
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                MandatoryLabel(
                                  text: 'height'.tr,
                                  style: TextStyle(
                                    color: AppPalette.textPrimary,
                                    fontSize: 15.sp,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                _buildUnitToggle(
                                  leftLabel: 'unit_cm'.tr,
                                  rightLabel: 'unit_ft_in'.tr,
                                  isLeftSelected: isCm,
                                  onToggle: (val) =>
                                      controller.toggleHeightUnit(val),
                                ),
                              ],
                            ),
                            SizedBox(height: 10.h),
                            // Edited in place (underlined) — no dialog.
                            isCm
                                ? InlineValueField(
                                    key: const ValueKey('h_cm'),
                                    value: hasHeight ? heightCm : null,
                                    unit: 'unit_cm'.tr,
                                    min: BMIController.minHeightCm,
                                    max: BMIController.maxHeightCm,
                                    showEdit: true,
                                    onChanged: controller.setHeight,
                                    onCommitted: controller.setHeightFromInput,
                                    onOutOfRange: _warnHeight,
                                  )
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      InlineValueField(
                                        key: const ValueKey('h_ft'),
                                        value: hasHeight
                                            ? curFt.toDouble()
                                            : null,
                                        unit: 'unit_ft'.tr,
                                        min: 3,
                                        max: 7,
                                        width: 44,
                                        hint: '0',
                                        onOutOfRange: _warnHeight,
                                        onCommitted: (f) {
                                          final inch =
                                              f * 12 + (hasHeight ? curIn : 0);
                                          if (inch < 47 || inch > 87) {
                                            _warnHeight();
                                          }
                                          controller.setHeightFromInput(
                                            BMIService.inchesToCm(inch),
                                          );
                                        },
                                      ),
                                      SizedBox(width: 10.w),
                                      InlineValueField(
                                        key: const ValueKey('h_in'),
                                        value: hasHeight
                                            ? curIn.toDouble()
                                            : null,
                                        unit: 'unit_in'.tr,
                                        min: 0,
                                        max: 11,
                                        width: 52,
                                        showEdit: true,
                                        onOutOfRange: _warnHeight,
                                        onCommitted: (i) {
                                          final inch =
                                              (hasHeight ? curFt : 5) * 12 + i;
                                          if (inch < 47 || inch > 87) {
                                            _warnHeight();
                                          }
                                          controller.setHeightFromInput(
                                            BMIService.inchesToCm(inch),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                            SizedBox(height: 4.h),
                            SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                activeTrackColor: const Color(0xFF2EC4B6),
                                inactiveTrackColor: AppPalette.border,
                                thumbColor: Colors.white,
                                thumbShape: BorderedRoundSliderThumbShape(
                                  enabledThumbRadius: 10.r,
                                  borderWidth: 2.5.w,
                                  borderColor: const Color(0xFF08B289),
                                  elevation: 2,
                                ),
                                overlayColor: const Color(0xFF08B289)
                                    .withValues(alpha: 0.12),
                                overlayShape: RoundSliderOverlayShape(
                                  overlayRadius: 18.r,
                                ),
                                trackHeight: 6.h,
                              ),
                              child: Slider(
                                value: hasHeight
                                    ? heightCm.clamp(
                                        BMIController.minHeightCm,
                                        BMIController.maxHeightCm,
                                      )
                                    : BMIController.minHeightCm,
                                min: BMIController.minHeightCm,
                                max: BMIController.maxHeightCm,
                                onChanged: (val) => controller.setHeight(
                                  isCm
                                      ? val.roundToDouble()
                                      : BMIService.inchesToCm(
                                          (val / 2.54).roundToDouble(),
                                        ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8.w),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    minHeightText,
                                    style: TextStyle(
                                      color: AppPalette.textSecondary,
                                      fontSize: 12.sp,
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    maxHeightText,
                                    style: TextStyle(
                                      color: AppPalette.textSecondary,
                                      fontSize: 12.sp,
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 12.h),

                      // Card 4: Weight Slider
                      CustomCard(
                        padding: EdgeInsets.all(14.w),
                        borderRadius: 18.r,
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                MandatoryLabel(
                                  text: 'weight'.tr,
                                  style: TextStyle(
                                    color: AppPalette.textPrimary,
                                    fontSize: 15.sp,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                _buildUnitToggle(
                                  leftLabel: 'unit_kg'.tr,
                                  rightLabel: 'unit_lb'.tr,
                                  isLeftSelected: isKg,
                                  onToggle: (val) =>
                                      controller.toggleWeightUnit(val),
                                ),
                              ],
                            ),
                            SizedBox(height: 10.h),
                            isKg
                                ? InlineValueField(
                                    key: const ValueKey('w_kg'),
                                    value: hasWeight ? weightKg : null,
                                    unit: 'unit_kg'.tr,
                                    decimals: 1,
                                    min: 30,
                                    max: 130,
                                    width: 110,
                                    showEdit: true,
                                    onChanged: controller.setWeight,
                                    onCommitted: controller.setWeightFromInput,
                                    onOutOfRange: _warnWeight,
                                  )
                                : InlineValueField(
                                    key: const ValueKey('w_lb'),
                                    value: hasWeight
                                        ? BMIService.kgToLbs(weightKg)
                                        : null,
                                    unit: 'unit_lb'.tr,
                                    decimals: 1,
                                    min: 66.1,
                                    max: 286.6,
                                    width: 110,
                                    showEdit: true,
                                    onOutOfRange: _warnWeight,
                                    onCommitted: (v) =>
                                        controller.setWeightFromInput(
                                          BMIService.lbsToKg(v),
                                        ),
                                  ),
                            SizedBox(height: 4.h),
                            SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                activeTrackColor: const Color(0xFF2FD1A6),
                                inactiveTrackColor: AppPalette.border,
                                thumbColor: Colors.white,
                                thumbShape: BorderedRoundSliderThumbShape(
                                  enabledThumbRadius: 10.r,
                                  borderWidth: 2.5.w,
                                  borderColor: const Color(0xFF08B289),
                                  elevation: 2,
                                ),
                                overlayColor: const Color(0xFF08B289)
                                    .withValues(alpha: 0.12),
                                overlayShape: RoundSliderOverlayShape(
                                  overlayRadius: 18.r,
                                ),
                                trackHeight: 6.h,
                              ),
                              child: Slider(
                                value: hasWeight
                                    ? weightKg.clamp(
                                        BMIController.minWeightKg,
                                        BMIController.maxWeightKg,
                                      )
                                    : BMIController.minWeightKg,
                                min: BMIController.minWeightKg,
                                max: BMIController.maxWeightKg,
                                onChanged: (val) => controller.setWeight(val),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8.w),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    minWeightText,
                                    style: TextStyle(
                                      color: AppPalette.textSecondary,
                                      fontSize: 12.sp,
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    maxWeightText,
                                    style: TextStyle(
                                      color: AppPalette.textSecondary,
                                      fontSize: 12.sp,
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 16.h),
                      // Calculate BMI Button: animates while it can be used.
                      AnimatedCtaButton(
                        text: 'calculate_bmi'.tr,
                        enablePulse: controller.canCalculate,
                        enableShimmer: controller.canCalculate,
                        leadingIcon: Image.asset(
                          AppAssets.calcilatorIcon,
                          width: 18.w,
                          height: 18.w,
                        ),
                        gradient: AppColors.ctaGradient,
                        borderRadius: BorderRadius.circular(26.r),
                        height: 48.h,
                        textStyle: TextStyle(
                          color: Colors.white,
                          fontSize: 15.sp,
                          fontFamily: 'Instrument Sans',
                          fontWeight: FontWeight.w700,
                        ),
                        onPressed: controller.canCalculate
                            ? () => _onCalculate(controller)
                            : null,
                      ),
                      SizedBox(height: 10.h),

                      // Reset Button
                      CustomGradientButton(
                        text: 'reset'.tr,
                        leadingIcon: Image.asset(
                          AppAssets.resetIcon,
                          width: 18.w,
                          height: 18.w,
                          color: const Color(0xFF00BD8E),
                        ),
                        isOutlined: true,
                        outlineColor: const Color(0xFF00BD8E),
                        borderRadius: BorderRadius.circular(26.r),
                        height: 48.h,
                        textStyle: TextStyle(
                          color: const Color(0xFF00BD8E),
                          fontSize: 15.sp,
                          fontFamily: 'Instrument Sans',
                          fontWeight: FontWeight.w700,
                        ),
                        onPressed: () => controller.resetInputs(),
                      ),
                      SizedBox(height: 24.h),
                    ],
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGenderCard({
    required String asset,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    const green = Color(0xFF09B389);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(10.w, 10.h, 10.w, 10.h),
        decoration: BoxDecoration(
          color: AppPalette.surface,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(
            color: isSelected ? const Color(0xFF8FE3C9) : AppPalette.mintBorder,
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0x2633D2AB),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88.w,
              height: 88.w,
              padding: EdgeInsets.all(3.w),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? green : AppPalette.border,
                  width: 2.w,
                ),
              ),
              child: ClipOval(child: Image.asset(asset, fit: BoxFit.cover)),
            ),
            SizedBox(height: 6.h),
            Text(
              label,
              style: TextStyle(
                fontSize: 15.sp,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
                color: isSelected
                    ? AppPalette.textPrimary
                    : AppPalette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnitToggle({
    required String leftLabel,
    required String rightLabel,
    required bool isLeftSelected,
    required ValueChanged<bool> onToggle,
  }) {
    return Container(
      padding: EdgeInsets.all(3.w),
      decoration: BoxDecoration(
        color: AppPalette.surfaceMuted,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: () => onToggle(true),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: isLeftSelected
                    ? const Color(0xFF08B289)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Text(
                leftLabel,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: isLeftSelected
                      ? Colors.white
                      : AppPalette.textSecondary,
                ),
              ),
            ),
          ),
          GestureDetector(
            onTap: () => onToggle(false),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: !isLeftSelected
                    ? const Color(0xFF08B289)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Text(
                rightLabel,
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                  color: !isLeftSelected
                      ? Colors.white
                      : AppPalette.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
