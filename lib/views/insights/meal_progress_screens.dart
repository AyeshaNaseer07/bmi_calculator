import 'dart:math' as math;

import 'package:bmi_calculator/core/constants/app_assets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';

import '../../controllers/meal_plan_controller.dart';
import '../widgets/animated_cta_button.dart';
import 'insight_common.dart';
import 'meal_screens.dart';
import '../../core/theme/app_palette.dart';
import '../../core/constants/app_colors.dart';
import '../widgets/cta_arrow_lottie.dart';

Color get _kDeep => const Color(0xFF006B4E);
Color get _kTrack => const Color(0xFFE3E8FB);

BoxDecoration _mintCard({double r = 24}) => BoxDecoration(
  color: AppPalette.surface,
  borderRadius: BorderRadius.circular(r.r),
  border: Border.all(color: kMintBorder, width: 1.4),
  boxShadow: [
    BoxShadow(
      color: const Color(0x1F33D2AB),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ],
);

/// "Breakfast Completed!" screen.
class MealCompletedScreen extends StatelessWidget {
  final MealInfo meal;
  const MealCompletedScreen({super.key, required this.meal});

  String get _milestone {
    switch (meal.slotKey) {
      case 'breakfast':
      case 'morning_snack':
        return 'morning_milestone'.tr;
      case 'lunch':
      case 'snack':
      case 'afternoon_snack':
        return 'midday_milestone'.tr;
      default:
        return 'evening_milestone'.tr;
    }
  }

  String get _message {
    switch (meal.slotKey) {
      case 'breakfast':
        return 'milestone_breakfast'.tr;
      case 'lunch':
        return 'milestone_lunch'.tr;
      case 'morning_snack':
      case 'snack':
      case 'afternoon_snack':
        return 'milestone_snack'.tr;
      default:
        return 'milestone_dinner'.tr;
    }
  }

  Widget _legend(String t, bool on) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7.w,
        height: 7.w,
        decoration: BoxDecoration(
          color: on ? _kDeep : AppPalette.border,
          shape: BoxShape.circle,
        ),
      ),
      SizedBox(width: 5.w),
      Text(
        t,
        style: bodyStyle(
          12.5,
          color: on ? _kDeep : AppPalette.textBody,
          weight: FontWeight.w700,
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final c = MealPlanController.to;
    return InsightScaffold(
      title: 'meal_completed'.trParams({'meal': meal.slot}),
      bottom: AnimatedCtaButton(
        text: 'view_your_progress'.tr,
        height: 52.h,
        borderRadius: BorderRadius.circular(28.r),
        gradient: AppColors.ctaGradient,
        textStyle: TextStyle(
          color: Colors.white,
          fontSize: 16.sp,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w600,
        ),
        alignTrailingToEnd: false,
        trailingIcon: CtaArrowLottie(size: 28.w),
        onPressed: () => Get.off(() => const StatsLoadingScreen()),
      ),
      body: Column(
        children: [
          SizedBox(height: 8.h),
          SizedBox(
            width: 150.w,
            height: 150.w,
            child: Lottie.asset(
              AppAssets.foodCompleteLottie,
              fit: BoxFit.contain,
              repeat: true,
            ),
          ),
          SizedBox(height: 12.h),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: ShapeDecoration(
              color: const Color(0x666CF8BB),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9999),
              ),
            ),
            child: Text(
              _milestone,
              style: TextStyle(
                color: const Color(0xFF00714D),
                fontSize: 14.sp,
                fontFamily: 'Plus Jakarta Sans',
                fontWeight: FontWeight.w700,
                height: 1.27,
                letterSpacing: 0.55,
              ),
            ),
          ),
          SizedBox(height: 8.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 6.w),
            child: Text(
              _message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppPalette.textBody,
                fontSize: 11.sp,
                fontFamily: 'Plus Jakarta Sans',
                fontWeight: FontWeight.w400,
                height: 1.82,
              ),
            ),
          ),
          SizedBox(height: 18.h),
          Obx(() {
            final perDay = c.mealsPerDay;
            final done = c.eatenOnDay(meal.day).clamp(0, perDay);
            final pct = (done / perDay * 100).round();
            return Container(
              padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 16.h),
              decoration: _mintCard(r: 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8.w,
                              height: 8.w,
                              decoration: BoxDecoration(
                                color: _kDeep,
                                shape: BoxShape.circle,
                              ),
                            ),
                            SizedBox(width: 6.w),
                            Flexible(
                              child: Text(
                                'day_of_total'.trParams({
                                  'day': '${meal.day}',
                                  'total': '${c.unlockedDays}',
                                }),
                                style: bodyStyle(
                                  14,
                                  color: _kDeep,
                                  weight: FontWeight.w800,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Flexible(
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8ECFB),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Text(
                            'clean_eating_plan'.tr,
                            style: bodyStyle(
                              12,
                              color: _kDeep,
                              weight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (done == 1
                                      ? 'meals_completed_one'
                                      : 'meals_completed_many')
                                  .trParams({'count': '$done'}),
                              style: headStyle(22, weight: FontWeight.w600),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              (perDay - done == 1
                                      ? 'meals_remaining_one'
                                      : 'meals_remaining_many')
                                  .trParams({'count': '${perDay - done}'}),
                              style: bodyStyle(13, color: AppPalette.textBody),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 44.w,
                        height: 44.w,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8ECFB),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.restaurant_rounded,
                          color: _kDeep,
                          size: 22.sp,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'daily_progress'.tr,
                          style: bodyStyle(
                            13,
                            color: AppPalette.textBody,
                            weight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '$pct%',
                        style: bodyStyle(
                          13,
                          color: _kDeep,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6.h),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5.r),
                    child: LinearProgressIndicator(
                      value: done / perDay,
                      minHeight: 8.h,
                      backgroundColor: _kTrack,
                      valueColor: AlwaysStoppedAnimation(_kDeep),
                    ),
                  ),
                  SizedBox(height: 10.h),
                  // Wraps when a day has 4–5 meals.
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 10.w,
                    runSpacing: 6.h,
                    children: [
                      for (final m in c.mealsFor(meal.day) ?? const [])
                        _legend(m.slot, c.isEaten(m.key)),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// "Your Progress" screen.
class MealProgressScreen extends StatelessWidget {
  const MealProgressScreen({super.key});

  Widget _statCard({
    required IconData icon,
    required Color tile,
    required Color iconColor,
    required Widget trailing,
    required String label,
    required Widget value,
  }) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 12.h),
        decoration: _mintCard(r: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 38.w,
                  height: 38.w,
                  decoration: BoxDecoration(
                    color: tile,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Icon(icon, size: 20.sp, color: iconColor),
                ),
                SizedBox(width: 6.w),
                // Long translations ("Obiettivo: 21") shrink instead of
                // overflowing the half-width card.
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: trailing,
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Text(
              label,
              style: bodyStyle(13, color: kInk, weight: FontWeight.w500),
            ),
            SizedBox(height: 2.h),
            value,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = MealPlanController.to;
    return InsightScaffold(
      title: 'your_progress'.tr,
      body: Obx(() {
        final totalDays = c.unlockedDays < 1 ? 1 : c.unlockedDays;
        final totalMeals = totalDays * c.mealsPerDay;
        final pct = (c.eatenInPlan / totalMeals * 100).round();
        final cur = c.currentDay;
        final streak = c.streak;
        final daysDone = c.daysCompleted;
        final phases = [
          'fresh_start_phase'.tr,
          'building_rhythm_phase'.tr,
          'steady_energy_phase'.tr,
          'vibrant_energy_phase'.tr,
          'strong_habits_phase'.tr,
          'balanced_living_phase'.tr,
          'final_stretch_phase'.tr,
        ];
        return Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            // Description and plan badge, vertically centred on each other.
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    'consistent_nourishment_balance'.tr,
                    textAlign: TextAlign.start,
                    style: bodyStyle(13.5, color: AppPalette.textBody),
                  ),
                ),
                SizedBox(width: 10.w),
                Flexible(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 6.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFA9EBD4),
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.eco_rounded, size: 14.sp, color: _kDeep),
                        SizedBox(width: 4.w),
                        Flexible(
                          child: Text(
                            c.unlockedWeeks <= 1
                                ? 'n_7_day_living_plan'.tr
                                : 'n_weeks_living_plan'.trParams({
                                    'count': '${c.unlockedWeeks}',
                                  }),
                            style: bodyStyle(
                              12,
                              color: _kDeep,
                              weight: FontWeight.w800,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 14.h),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28.r),
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    const Color(0xFFD6F6E8),
                    AppPalette.surface,
                    const Color(0xFFD6F6E8),
                  ],
                  stops: [0.0, 0.5, 1.0],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0x1A33D2AB),
                    blurRadius: 10,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  SizedBox(
                    width: 190.w,
                    height: 190.w,
                    child: CustomPaint(
                      painter: _RingPainter(daysDone / totalDays),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '$daysDone ',
                                    style: headStyle(34),
                                  ),
                                  TextSpan(
                                    text: '/ $totalDays',
                                    style: headStyle(
                                      20,
                                      weight: FontWeight.w500,
                                      color: AppPalette.textBody,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              'days_completed'.tr,
                              style: bodyStyle(
                                12,
                                color: AppPalette.textBody,
                                weight: FontWeight.w700,
                              ).copyWith(letterSpacing: 0.5),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 6.h),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 4.h,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFC9F7E3),
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6.w,
                                    height: 6.w,
                                    decoration: BoxDecoration(
                                      color: _kDeep,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  SizedBox(width: 5.w),
                                  Flexible(
                                    child: Text(
                                      'pct_reached'.trParams({'pct': '$pct'}),
                                      style: bodyStyle(
                                        12,
                                        color: _kDeep,
                                        weight: FontWeight.w800,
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
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.verified_rounded, size: 18.sp, color: _kDeep),
                      SizedBox(width: 6.w),
                      Flexible(
                        child: Text(
                          'day_phase'.trParams({
                            'day': '$cur',
                            // 7 phases spread across the plan's length.
                            'phase':
                                phases[((cur - 1) * phases.length ~/ totalDays)
                                    .clamp(0, phases.length - 1)],
                          }),
                          style: bodyStyle(
                            13.5,
                            color: AppPalette.textPrimary,
                            weight: FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),
            Obx(() {
              final logged = c.eatenInPlan;
              return Row(
                children: [
                  _statCard(
                    icon: Icons.restaurant_rounded,
                    tile: const Color(0xFFE8ECFB),
                    iconColor: _kDeep,
                    trailing: Text(
                      'target_count'.trParams({'count': '$totalMeals'}),
                      style: bodyStyle(
                        12.5,
                        color: kInk,
                        weight: FontWeight.w800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    label: 'meals_logged'.tr,
                    value: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: '$logged', style: headStyle(22)),
                          TextSpan(
                            text: ' / $totalMeals',
                            style: headStyle(
                              15,
                              weight: FontWeight.w500,
                              color: AppPalette.textBody,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  _statCard(
                    icon: Icons.local_fire_department_rounded,
                    tile: const Color(0xFFFFE9E7),
                    iconColor: const Color(0xFFE5392B),
                    trailing: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE3E0),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Text(
                        'active'.tr,
                        style: bodyStyle(
                          12,
                          color: const Color(0xFFD62B1F),
                          weight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    label: 'current_streak'.tr,
                    value: Text(
                      (streak == 1 ? 'streak_days_one' : 'streak_days_many')
                          .trParams({'count': '$streak'}),
                      style: headStyle(22, weight: FontWeight.w600),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              );
            }),
            SizedBox(height: 12.h),
            Container(
              padding: EdgeInsetsDirectional.fromSTEB(12.w, 12.h, 14.w, 12.h),
              decoration: _mintCard(r: 18),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 30.w,
                        height: 30.w,
                        decoration: BoxDecoration(
                          color: const Color(0xFFC9F7E3),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.trending_up_rounded,
                          size: 17.sp,
                          color: _kDeep,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          'overall_plan_progress'.tr,
                          style: bodyStyle(
                            14,
                            color: kInk,
                            weight: FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text('$pct%', style: headStyle(19, color: _kDeep)),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5.r),
                    child: LinearProgressIndicator(
                      value: pct / 100,
                      minHeight: 8.h,
                      backgroundColor: _kTrack,
                      valueColor: AlwaysStoppedAnimation(_kDeep),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'day_of_total'.trParams({
                            'day': '$cur',
                            'total': '$totalDays',
                          }),
                          style: bodyStyle(
                            12.5,
                            color: AppPalette.textBody,
                            weight: FontWeight.w500,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Flexible(
                        child: Text(
                          (totalDays - cur == 1
                                  ? 'days_remaining_one'
                                  : 'days_remaining_many')
                              .trParams({'count': '${totalDays - cur}'}),
                          style: bodyStyle(
                            12.5,
                            color: AppPalette.textBody,
                            weight: FontWeight.w500,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 14.h),
            Container(
              width: double.infinity,
              height: 82.h,
              padding: EdgeInsets.only(
                top: 14.h,
                left: 16.w,
                right: 16.w,
                bottom: 14.h,
              ),
              clipBehavior: Clip.antiAlias,
              decoration: ShapeDecoration(
                color: const Color(0xFFF7FFF1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                shadows: [
                  BoxShadow(
                    color: const Color(0x0C000000),
                    blurRadius: 2,
                    offset: Offset(0, 1),
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Image.asset(AppAssets.mealProgress),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'daily_wisdom'.tr,
                          style: TextStyle(
                            color: const Color(0xFF006948),
                            fontSize: 11.sp,
                            fontFamily: 'Plus Jakarta Sans',
                            fontWeight: FontWeight.w700,
                            height: 1.27,
                            letterSpacing: 0.28,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          'keep_going_small_daily_choices_build'.tr,
                          style: TextStyle(
                            color: AppPalette.textPrimary,
                            fontSize: 13.sp,
                            fontFamily: 'Playpen Sans Deva',
                            fontWeight: FontWeight.w400,
                            height: 1.48,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  _RingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final p = progress.isNaN ? 0.0 : progress.clamp(0.0, 1.0);
    final done = p >= 1.0;
    final rect =
        Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);
    final bg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = _kTrack;
    final fg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: done
            // Full ring: ends on the start colour, so there is no seam.
            ? const [_kRingStart, _kRingEnd, _kRingStart]
            : const [_kRingStart, _kRingEnd],
      ).createShader(rect);
    canvas.drawArc(rect, 0, math.pi * 2, false, bg);
    if (p <= 0) return;
    if (done) {
      // Butt caps: round caps would overlap at the top and show a line.
      fg.strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, 0, math.pi * 2, false, fg);
      return;
    }
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * p, false, fg);
    // The round start cap pokes back past 12 o'clock, where the sweep
    // gradient is at its light end colour; that showed as a light line
    // across the start. Repaint the cap in the start colour.
    final r = rect.width / 2;
    canvas.drawCircle(
      Offset(rect.center.dx, rect.center.dy - r),
      stroke / 2,
      Paint()..color = _kRingStart,
    );
  }

  static const _kRingStart = Color(0xFF006B4E);
  static const _kRingEnd = Color(0xFF2FD4A8);

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.progress != progress;
}
