import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';

import '../../controllers/meal_plan_controller.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../meal_setup/meal_setup_flow.dart';
import '../onboarding/soft_paywall_screen.dart';
import 'insight_common.dart';
import 'meal_cooking_loader.dart';
import 'meal_plan_data.dart';
import 'meal_progress_screens.dart';
import '../../core/theme/app_palette.dart';

export 'meal_plan_data.dart';
export 'meal_progress_screens.dart';

Color get _kDeep => const Color(0xFF006B4E);
const Color _kDeepFill = Color(0xFF006B4E);
Color get _kLav => const Color(0xFFEDEFFB);

/// "1 Week Meal Plan" — the Meal Planner list.
class DailyMealPlanScreen extends StatelessWidget {
  const DailyMealPlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = MealPlanController.to;
    return Obx(() => _build(c.totalWeeks, c.isTranslatingPlan));
  }

  Widget _build(int weeks, bool translating) {
    return InsightScaffold(
      title: weeks <= 1
          ? 'n_1_week_meal_plan'.tr
          : 'n_weeks_meal_plan'.trParams({'count': '$weeks'}),
      trailing: Tooltip(
        message: 'ms_edit_preferences'.tr,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: MealSetupFlow.openSetup,
          child: Container(
            width: 36.w,
            height: 36.w,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppPalette.surface,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFD5F2E8), width: 1.2),
            ),
            child: Icon(Icons.tune_rounded, size: 20.w, color: _kDeep),
          ),
        ),
      ),
      // Until every week is in the selected language, just the loader, in the
      // middle of the screen.
      scroll: false,
      body: translating
          ? const _PlanTranslating()
          : CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 2.h),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              'meal_planner'.tr,
                              style: TextStyle(
                                color: AppPalette.textPrimary,
                                fontSize: 18.sp,
                                fontFamily: 'Plus Jakarta Sans',
                                fontWeight: FontWeight.w600,
                                height: 1.33,
                                letterSpacing: -0.18,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Tooltip(
                            message: 'your_progress'.tr,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                final c = MealPlanController.to;
                                if (c.unlockedWeeks < 1) {
                                  _openWeekPaywall(1);
                                } else {
                                  Get.to(() => const StatsLoadingScreen());
                                }
                              },
                              child: Container(
                                width: 36.w,
                                height: 36.w,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppPalette.surface,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFD5F2E8),
                                    width: 1.2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0x1F33D2AB),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: ProgressChartIcon(
                                  size: 20.w,
                                  color: _kDeep,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      const _TargetBanner(),
                      const _AiFallbackBanner(),
                      SizedBox(height: 12.h),
                    ],
                  ),
                ),
                // The weeks and days stay at the top while the meals scroll.
                const PinnedHeaderSliver(child: _DayBars()),
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      SizedBox(height: 4.h),
                      const _DayMeals(),
                      SizedBox(height: 4.h),
                      const _PlanDisclaimer(),
                      SizedBox(height: 10.h),
                      TipBanner(text: 'remember_portions'.tr),
                      SizedBox(height: 20.h),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

/// Shown in place of the plan while its weeks are put into the language that
/// was just selected: the loading animation in the middle of the screen.
class _PlanTranslating extends StatelessWidget {
  const _PlanTranslating();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'ai_plan_translating'.tr,
      // The header above takes room; this lifts the loader to the screen's
      // middle.
      child: Padding(
        padding: EdgeInsets.only(bottom: 60.h, left: 24.w, right: 24.w),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // The ring in the same teal-to-blue as the app's CTA buttons.
              ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (bounds) =>
                    AppColors.ctaGradient.createShader(bounds),
                child: Lottie.asset(
                  AppAssets.loadingLottie,
                  width: 150.w,
                  height: 150.w,
                  fit: BoxFit.contain,
                  animate: !MediaQuery.disableAnimationsOf(context),
                  delegates: LottieDelegates(
                    values: [
                      ValueDelegate.color(const ['**'], value: Colors.white),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                'ai_plan_translating'.tr,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppPalette.textSecondary,
                  fontSize: 14.sp,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StatsLoadingScreen extends StatefulWidget {
  const StatsLoadingScreen({super.key});

  @override
  State<StatsLoadingScreen> createState() => _StatsLoadingScreenState();
}

class _StatsLoadingScreenState extends State<StatsLoadingScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) Get.off(() => const MealProgressScreen());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Lottie.asset(AppAssets.statsLottie, width: 360.w, height: 360.w),
      ),
    );
  }
}

class _TargetBanner extends StatelessWidget {
  const _TargetBanner();

  @override
  Widget build(BuildContext context) {
    final c = MealPlanController.to;
    if (c.targetKcal <= 0) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: _kLav,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Text(
        'daily_target_line'.trParams({
          'kcal': '${c.targetKcal}',
          'goal': c.goal,
        }),
        style: TextStyle(
          color: AppPalette.textPrimary,
          fontSize: 12.sp,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w600,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _AiFallbackBanner extends StatelessWidget {
  const _AiFallbackBanner();

  @override
  Widget build(BuildContext context) {
    final c = MealPlanController.to;
    return Obx(() {
      if (!c.aiFailed.value || c.isAiPlan) return const SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.only(top: 8.h),
        child: _StatusCard(text: 'ai_plan_fallback'.tr, onRetry: c.retryAiPlan),
      );
    });
  }
}

class _StatusCard extends StatelessWidget {
  final String text;
  final VoidCallback? onRetry;
  const _StatusCard({required this.text, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(0xFFDDF4EC)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: bodyStyle(
                13,
                color: AppPalette.textBody,
                weight: FontWeight.w500,
              ),
            ),
          ),
          if (onRetry != null) ...[
            SizedBox(width: 10.w),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onRetry,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 7.h),
                decoration: BoxDecoration(
                  color: _kDeepFill,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  'retry_btn'.tr,
                  style: bodyStyle(
                    13,
                    color: Colors.white,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Placeholder while a generated week is loading or after it failed.
class _WeekStatus extends StatelessWidget {
  final int week;

  /// The week's meals have arrived: let the loader finish its fill first.
  final bool done;
  final VoidCallback? onFinished;

  const _WeekStatus({required this.week, this.done = false, this.onFinished});

  @override
  Widget build(BuildContext context) {
    final c = MealPlanController.to;
    return Obx(() {
      final weekFailed = c.isWeekFailed(week);
      final weekLoading = c.isWeekLoading(week);
      final failed = !done && weekFailed;
      if (!done && !failed && !weekLoading) {
        // Not requested yet (e.g. a week picked far ahead).
        WidgetsBinding.instance.addPostFrameCallback((_) => c.ensureWeek(week));
      }
      return Padding(
        padding: EdgeInsets.only(bottom: 14.h),
        child: failed
            ? _StatusCard(
                text: 'ai_week_failed'.tr,
                onRetry: () => c.ensureWeek(week),
              )
            : MealCookingLoader(week: week, done: done, onFinished: onFinished),
      );
    });
  }
}

/// Opens the paywall that unlocks meal plan weeks, from [week] on.
void _openWeekPaywall(int week) {
  Get.to(
    () => SoftPaywallScreen(
      mealWeekUnlock: true,
      onUnlocked: () {
        final c = MealPlanController.to;
        if (c.isWeekUnlocked(week)) {
          c.selectWeek(week);
        } else if (c.unlockedWeeks > 0) {
          c.selectWeek(c.unlockedWeeks);
        }
      },
    ),
    transition: Transition.downToUp,
    curve: Curves.easeOutCubic,
  );
}

/// Shown instead of a week's meals until that week is bought.
class _LockedWeek extends StatelessWidget {
  final int week;
  const _LockedWeek({required this.week});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 14.h),
      padding: EdgeInsets.fromLTRB(18.w, 22.h, 18.w, 18.h),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: const Color(0xFFDDF4EC)),
        boxShadow: [
          BoxShadow(
            color: const Color(0x1F33D2AB),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Image.asset(AppAssets.preIcon, width: 72.w, height: 72.w),
          SizedBox(height: 10.h),
          Text(
            'week_locked_title'.trParams({'n': '$week'}),
            textAlign: TextAlign.center,
            style: headStyle(17, weight: FontWeight.w700),
          ),
          SizedBox(height: 6.h),
          Text(
            'week_locked_message'.tr,
            textAlign: TextAlign.center,
            style: bodyStyle(13, color: AppPalette.textBody),
          ),
          SizedBox(height: 16.h),
          GradientActionButton(
            text: 'unlock_now'.tr,
            onTap: () => _openWeekPaywall(week),
          ),
        ],
      ),
    );
  }
}

/// Horizontal "Week 1 … Week N" selector for long AI plans.
class _WeekSelector extends StatefulWidget {
  const _WeekSelector();

  @override
  State<_WeekSelector> createState() => _WeekSelectorState();
}

class _WeekSelectorState extends State<_WeekSelector> {
  final GlobalKey _selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Bring the current week into view when the screen opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _selectedKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx, alignment: 0.5);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = MealPlanController.to;
    return Obx(() {
      final selected = c.selectedWeek;
      c.purchasedWeeks.value;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.only(top: 7.h),
        child: Row(
          children: [
            for (int w = 1; w <= c.totalWeeks; w++)
              _chip(c, w, selected == w, w == selected ? _selectedKey : null),
          ],
        ),
      );
    });
  }

  Widget _chip(MealPlanController c, int week, bool selected, Key? key) {
    final first = (week - 1) * 7 + 1;
    final done = [for (int d = first; d < first + 7; d++) c.eatenOnDay(d)]
        .every((n) => n >= c.mealsPerDay);
    final locked = !c.isWeekUnlocked(week);
    return GestureDetector(
      key: key,
      behavior: HitTestBehavior.opaque,
      onTap: () {
        c.selectWeek(week);
        if (locked) _openWeekPaywall(week);
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            margin: EdgeInsetsDirectional.only(end: 6.w),
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 7.h),
            decoration: BoxDecoration(
              color: locked
                  ? const Color(0xFFECEDF2)
                  : selected
                  ? _kDeepFill
                  : (done ? const Color(0xFFC9F7E3) : AppPalette.surface),
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(
                color: locked
                    ? const Color(0xFFECEDF2)
                    : selected
                    ? _kDeepFill
                    : const Color(0xFFD5F2E8),
                width: 1.2,
              ),
            ),
            child: Text(
              'week_n'.trParams({'n': '$week'}),
              style: bodyStyle(
                12.5,
                color: locked
                    ? const Color(0xFF6B7280)
                    : selected
                    ? Colors.white
                    : _kDeep,
                weight: FontWeight.w700,
              ),
            ),
          ),
          if (locked)
            PositionedDirectional(
              top: -7.h,
              end: 0,
              child: Image.asset(AppAssets.preIcon, width: 24.w, height: 24.w),
            ),
        ],
      ),
    );
  }
}

class _PlanDisclaimer extends StatelessWidget {
  const _PlanDisclaimer();

  @override
  Widget build(BuildContext context) {
    final c = MealPlanController.to;
    return PrecautionCard(
      // Under 18 the key message is to not follow this plan at all.
      lead: c.needsCare
          ? 'under_18_warning'.tr
          : 'this_plan_is_general_guidance_not'.tr,
      body: 'plan_based_on'.tr,
    );
  }
}

/// Day selector + the three meals of the selected day.
class _DayMeals extends StatelessWidget {
  const _DayMeals();

  static Widget _dayChip(MealPlanController c, int d) {
    final selected = c.selectedDay.value == d;
    final done = c.eatenOnDay(d) >= c.mealsPerDay;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => c.selectedDay.value = d,
        child: Container(
          margin: EdgeInsets.symmetric(horizontal: 2.w),
          padding: EdgeInsets.symmetric(vertical: 7.h),
          decoration: BoxDecoration(
            // Selected stays deep green in both themes (white text on it).
            color: selected
                ? _kDeepFill
                : (done ? const Color(0xFFC9F7E3) : AppPalette.surface),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: selected ? _kDeepFill : const Color(0xFFD5F2E8),
              width: 1.2,
            ),
          ),
          child: Column(
            children: [
              Text(
                'day_caps'.tr,
                style: bodyStyle(
                  8.5,
                  color: selected ? Colors.white70 : AppPalette.textSecondary,
                  weight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                '$d',
                style: headStyle(
                  15,
                  color: selected ? Colors.white : _kDeep,
                  weight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = MealPlanController.to;
    return Obx(() {
      final day = c.selectedDay.value.clamp(1, c.totalDays).toInt();
      final week = c.selectedWeek;
      if (!c.isWeekUnlocked(week)) return _LockedWeek(week: week);
      return _WeekMeals(week: week, meals: c.mealsFor(day));
    });
  }
}

/// Week selector (long plans) and the days of the selected week. Pinned at the
/// top of the screen while the meals scroll under it.
class _DayBars extends StatelessWidget {
  const _DayBars();

  @override
  Widget build(BuildContext context) {
    final c = MealPlanController.to;
    final bars = Obx(() {
      final week = c.selectedWeek;
      final first = (week - 1) * 7 + 1;
      final last = (first + 6).clamp(first, c.totalDays).toInt();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (c.totalWeeks > 1) ...[
            const _WeekSelector(),
            SizedBox(height: 10.h),
          ],
          Row(
            children: [
              for (int d = first; d <= last; d++) _DayMeals._dayChip(c, d),
            ],
          ),
        ],
      );
    });
    // Frosted, so meals passing under it stay out of the way.
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: double.infinity,
          color: Colors.white.withValues(alpha: 0.78),
          padding: EdgeInsets.only(top: 6.h, bottom: 10.h),
          child: bars,
        ),
      ),
    );
  }
}

class _WeekMeals extends StatefulWidget {
  final int week;
  final List<MealInfo>? meals;
  const _WeekMeals({required this.week, required this.meals});

  @override
  State<_WeekMeals> createState() => _WeekMealsState();
}

class _WeekMealsState extends State<_WeekMeals> {
  /// Week whose loader is playing its finish before the meals show.
  int? _finishing;

  @override
  void didUpdateWidget(covariant _WeekMeals old) {
    super.didUpdateWidget(old);
    if (old.week != widget.week) {
      _finishing = null;
    } else if (old.meals == null &&
        widget.meals != null &&
        MealPlanController.to.isAiPlan) {
      _finishing = widget.week;
    }
  }

  @override
  Widget build(BuildContext context) {
    final meals = widget.meals;
    final loading = meals == null || _finishing == widget.week;
    final Widget child = loading
        ? KeyedSubtree(
            key: ValueKey('loader_${widget.week}'),
            child: _WeekStatus(
              week: widget.week,
              done: meals != null,
              onFinished: () {
                if (mounted) setState(() => _finishing = null);
              },
            ),
          )
        : Column(
            key: const ValueKey('meals'),
            children: [for (final m in meals) _MealCard(meal: m)],
          );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(a),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class _MealCard extends StatelessWidget {
  final MealInfo meal;
  const _MealCard({required this.meal});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: Container(
        padding: EdgeInsetsDirectional.fromSTEB(14.w, 14.h, 12.w, 12.h),
        decoration: BoxDecoration(
          color: AppPalette.surface,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: const Color(0xFFDDF4EC)),
          boxShadow: [
            BoxShadow(
              color: const Color(0x1F33D2AB),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 86.w,
              height: 86.w,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: AssetOrPlaceholder(
                      asset: meal.photo,
                      url: meal.imageUrl,
                      loading: meal.photoPending,
                      circle: true,
                    ),
                  ),
                  PositionedDirectional(
                    end: -4.w,
                    bottom: 2.h,
                    child: Image.asset(meal.badge, width: 30.w, height: 30.w),
                  ),
                ],
              ),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            meal.slot.toUpperCase(),
                            style: TextStyle(
                              color: const Color(0xFF006948),
                              fontSize: 11.sp,
                              fontFamily: 'Plus Jakarta Sans',
                              fontWeight: FontWeight.w700,
                              height: 1.27,
                              letterSpacing: 0.55,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 6.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDDF8EC),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_fire_department_rounded,
                              size: 13.sp,
                              color: _kDeep,
                            ),
                            SizedBox(width: 3.w),
                            Flexible(
                              child: Text(
                                '${meal.kcal} ${'unit_kcal'.tr}',
                                style: bodyStyle(
                                  12,
                                  color: _kDeep,
                                  weight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 3.h),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      meal.name,
                      style: TextStyle(
                        color: AppPalette.textPrimary,
                        fontSize: 18.sp,
                        fontFamily: 'Plus Jakarta Sans',
                        fontWeight: FontWeight.w600,
                        height: 1.33,
                        letterSpacing: -0.18,
                      ),
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    meal.blurb,
                    style: TextStyle(
                      color: AppPalette.textBody,
                      fontSize: 13.sp,
                      fontFamily: 'Plus Jakarta Sans',
                      fontWeight: FontWeight.w400,
                      height: 1.38,
                      letterSpacing: 0.06,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Row(
                    children: [
                      Image.asset(
                        AppAssets.mealProtein,
                        width: 16.w,
                        height: 16.h,
                      ),
                      SizedBox(width: 5.w),
                      Expanded(
                        child: Text(
                          meal.tag,
                          style: TextStyle(
                            color: AppPalette.textBody,
                            fontSize: 11.sp,
                            fontFamily: 'Plus Jakarta Sans',
                            fontWeight: FontWeight.w700,
                            height: 1.27,
                            letterSpacing: 0.44,
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Obx(() {
                        final done = MealPlanController.to.isEaten(meal.key);
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (done) ...[
                              Icon(
                                Icons.check_circle_rounded,
                                size: 24.sp,
                                color: kGreen,
                              ),
                              SizedBox(width: 8.w),
                            ],
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () =>
                                  Get.to(() => MealDetailScreen(meal: meal)),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 18.w,
                                  vertical: 7.h,
                                ),
                                decoration: BoxDecoration(
                                  color: _kDeepFill,
                                  borderRadius: BorderRadius.circular(20.r),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0x33006B4E),
                                      blurRadius: 6,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  'view'.tr,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.sp,
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontWeight: FontWeight.w600,
                                    height: 1.29,
                                    letterSpacing: 0.14,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TealPill extends StatelessWidget {
  final IconData icon;
  final String text;
  const _TealPill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: const Color(0xFF33D2AB),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16.sp, color: Colors.white),
          SizedBox(width: 6.w),
          Text(
            text,
            style: TextStyle(
              color: Colors.white,
              fontSize: 12.sp,
              fontFamily: 'Plus Jakarta Sans',
              fontWeight: FontWeight.w700,
              height: 1.27,
              letterSpacing: 0.44,
            ),
          ),
        ],
      ),
    );
  }
}

/// "Today's Lunch" detail screen.
class MealDetailScreen extends StatelessWidget {
  final MealInfo meal;
  const MealDetailScreen({super.key, required this.meal});

  /// One line that shrinks to its column.
  Widget _fitted(Text text) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 2.w),
    child: FittedBox(fit: BoxFit.scaleDown, child: text),
  );

  Widget _macro(String label, String value, String sub, {bool hi = false}) {
    return Expanded(
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 3.w),
        padding: EdgeInsets.symmetric(vertical: 10.h),
        decoration: BoxDecoration(
          color: hi ? const Color(0xFF8FF0CD).withValues(alpha: 0.6) : _kLav,
          borderRadius: BorderRadius.circular(4.r),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            SizedBox(
              width: double.infinity,
              child: Column(
                children: [
                  _fitted(
                    Text(
                      label,
                      maxLines: 1,
                      style: bodyStyle(
                        11,
                        color: hi ? _kDeep : AppPalette.textBody,
                        weight: FontWeight.w600,
                      ).copyWith(letterSpacing: 0.4),
                    ),
                  ),
                  SizedBox(height: 4.h),
                  _fitted(
                    Text(
                      value,
                      maxLines: 1,
                      style: headStyle(20, weight: FontWeight.w700),
                    ),
                  ),
                  SizedBox(height: 2.h),
                  _fitted(
                    Text(
                      sub,
                      maxLines: 1,
                      style: bodyStyle(
                        12,
                        color: hi ? _kDeep : AppPalette.textSecondary,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (hi)
              PositionedDirectional(
                top: -6.h,
                end: 4.w,
                child: Container(
                  width: 7.w,
                  height: 7.w,
                  decoration: BoxDecoration(
                    color: _kDeep,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _dot(Color c, String t) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 9.w,
        height: 9.w,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      ),
      SizedBox(width: 6.w),
      Text(
        t,
        style: bodyStyle(
          12.5,
          color: AppPalette.textPrimary,
          weight: FontWeight.w600,
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return InsightScaffold(
      title: meal.day == 1
          ? 'todays_meal'.trParams({'meal': meal.slot})
          : 'day_meal'.trParams({'day': '${meal.day}', 'meal': meal.slot}),
      bottom: Obx(() {
        final eaten = MealPlanController.to.isEaten(meal.key);
        return GradientActionButton(
          text: eaten ? 'marked'.tr : 'mark_as_eaten'.tr,
          leading: Icons.check_circle_outline_rounded,
          onTap: eaten
              ? null
              : () {
                  MealPlanController.to.markEaten(meal.key);
                  Get.off(() => MealCompletedScreen(meal: meal));
                },
        );
      }),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: _TealPill(
                    icon: Icons.wb_sunny_outlined,
                    text: 'day_dot_meal'.trParams({
                      'day': '${meal.day}',
                      'meal': meal.slot,
                    }),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              _TealPill(icon: Icons.schedule_rounded, text: meal.time),
            ],
          ),
          SizedBox(height: 12.h),
          // Hero photo with overlays
          AspectRatio(
            aspectRatio: 1023 / 639,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20.r),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Live: the photo may arrive while this screen is open.
                  Obx(() {
                    final live =
                        MealPlanController.to
                            .mealsFor(meal.day)
                            ?.firstWhereOrNull((m) => m.key == meal.key) ??
                        meal;
                    return AssetOrPlaceholder(
                      asset: live.photo,
                      url: live.imageUrl,
                      loading: live.photoPending,
                      fit: BoxFit.cover,
                      radius: 0,
                    );
                  }),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.62),
                          ],
                          stops: const [0.0, 0.55, 1.0],
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    top: 10.h,
                    start: 10.w,
                    end: 10.w,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(18.r),
                        ),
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
                                'balanced_meal_kcal'.trParams({
                                  'meal': meal.slot.toUpperCase(),
                                  'kcal': '${meal.kcal}',
                                }),
                                style: bodyStyle(
                                  11.5,
                                  color: _kDeep,
                                  weight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12.w,
                    right: 12.w,
                    bottom: 10.h,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Full width; wraps so the whole name is shown.
                        Text(
                          meal.name,
                          style: headStyle(
                            18.5,
                            color: Colors.white,
                            weight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Text(
                                meal.heroLine,
                                style: bodyStyle(
                                  9.sp,
                                  color: Colors.white,
                                  weight: FontWeight.w500,
                                ),
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 6.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(16.r),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.schedule_rounded,
                                    size: 14.sp,
                                    color: _kDeep,
                                  ),
                                  SizedBox(width: 4.w),
                                  Text(
                                    meal.prep,
                                    style: bodyStyle(
                                      12,
                                      color: kInk,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 12.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              for (int i = 0; i < meal.chips.length; i++)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: i == 0 ? const Color(0xFFC5F6E3) : _kLav,
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  child: Text(
                    meal.chips[i],
                    style: bodyStyle(
                      12.5,
                      color: _kDeep,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 14.h),
          // Nutrition summary
          Container(
            padding: EdgeInsets.fromLTRB(12.w, 14.h, 12.w, 6.h),
            decoration: BoxDecoration(
              color: AppPalette.surface,
              borderRadius: BorderRadius.circular(24.r),
              border: Border.all(color: kMintBorder, width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: const Color(0x1F33D2AB),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Image.asset(
                      AppAssets.mealSlotLunch,
                      width: 14.w,
                      height: 14.h,
                    ),
                    SizedBox(width: 4.w),
                    Flexible(
                      child: Text(
                        'nutrition_summary'.tr,
                        style: headStyle(16, weight: FontWeight.w600),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'target_pct_daily'.trParams({'pct': '${meal.target}'}),
                        textAlign: TextAlign.end,
                        style: bodyStyle(12, color: AppPalette.textBody),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                Row(
                  children: [
                    _macro('energy_caps'.tr, '${meal.kcal}', 'unit_kcal'.tr),
                    _macro(
                      'protein_caps'.tr,
                      '${meal.protein}${'unit_g'.tr}',
                      '${meal.proteinPct}%',
                      hi: true,
                    ),
                    _macro(
                      'carbs_caps'.tr,
                      '${meal.carbs}${'unit_g'.tr}',
                      '${meal.carbsPct}%',
                    ),
                    _macro(
                      'fat_caps'.tr,
                      '${meal.fat}${'unit_g'.tr}',
                      '${meal.fatPct}%',
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5.r),
                  child: SizedBox(
                    height: 9.h,
                    child: Row(
                      children: [
                        Expanded(
                          flex: meal.proteinPct,
                          child: Container(color: _kDeep),
                        ),
                        Expanded(
                          flex: meal.carbsPct,
                          child: Container(color: const Color(0xFF3EE0A8)),
                        ),
                        Expanded(
                          flex: meal.fatPct,
                          child: Container(color: AppPalette.border),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 8.h),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 10.w,
                  runSpacing: 4.h,
                  children: [
                    _dot(_kDeep, 'protein'.tr),
                    _dot(const Color(0xFF3EE0A8), 'carbs'.tr),
                    _dot(AppPalette.textMuted, 'healthy_fats'.tr),
                  ],
                ),
                SizedBox(height: 6.h),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Get.to(() => IngredientsScreen(meal: meal)),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: AppPalette.surface,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: kMintBorder, width: 1.4),
              ),
              child: Row(
                children: [
                  Image.asset(AppAssets.flowerIcon, width: 22.w, height: 24.h),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      'ingredients'.tr,
                      style: headStyle(18, weight: FontWeight.w600),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    'items_count'.trParams({
                      'count': '${meal.ingredients.length}',
                    }),
                    style: bodyStyle(
                      14,
                      color: _kDeep,
                      weight: FontWeight.w700,
                    ),
                    maxLines: 1,
                  ),
                  SizedBox(width: 8.w),
                  Icon(Icons.arrow_forward_ios, size: 15.sp),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ingredients list.
class IngredientsScreen extends StatelessWidget {
  final MealInfo meal;
  const IngredientsScreen({super.key, required this.meal});

  @override
  Widget build(BuildContext context) {
    return InsightScaffold(
      title: 'ingredients'.tr,
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(6.w, 10.h, 6.w, 10.h),
            decoration: BoxDecoration(
              color: AppPalette.surface,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: kMintBorder, width: 1.4),
            ),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(0, 0, 4.w, 8.h),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          AppAssets.flowerIcon,
                          width: 16.w,
                          height: 18.h,
                        ),
                        SizedBox(width: 6.w),
                        Flexible(
                          child: Text(
                            'items_count'.trParams({
                              'count': '${meal.ingredients.length}',
                            }),
                            style: TextStyle(
                              color: const Color(0xFF006948),
                              fontSize: 14.sp,
                              fontFamily: 'Plus Jakarta Sans',
                              fontWeight: FontWeight.w600,
                              height: 1.27,
                              letterSpacing: 0.44,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (meal.portionLabel.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(bottom: 6.h),
                    child: Text(
                      'portion_adjusted'.trParams({
                        'portion': meal.portionLabel,
                      }),
                      style: TextStyle(
                        color: AppPalette.textSecondary,
                        fontSize: 11.sp,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                for (final ing in meal.ingredients)
                  Container(
                    margin: EdgeInsets.only(bottom: 6.h),
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 6.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEBFAF4),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36.w,
                          height: 36.w,
                          decoration: BoxDecoration(
                            color: AppPalette.surface,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.check_circle_outline_rounded,
                            size: 20.sp,
                            color: _kDeep,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Text(
                            ing[0],
                            style: bodyStyle(
                              16,
                              color: kInk,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Text(
                          ing[1],
                          style: bodyStyle(
                            13,
                            color: AppPalette.textBody,
                            weight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(width: 4.w),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: 18.h),
          TipBanner(text: meal.note),
        ],
      ),
    );
  }
}
