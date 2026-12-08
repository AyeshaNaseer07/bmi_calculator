import 'dart:math' as math;

import 'package:bmi_calculator/core/constants/app_assets.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../controllers/weight_tracker_controller.dart';
import '../../core/routes/app_routes.dart';
import '../widgets/app_background.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/custom_card.dart';
import '../widgets/custom_gradient_button.dart';
import '../../core/theme/app_palette.dart';

class WeightTrackingScreen extends StatelessWidget {
  final bool showBackButton;
  const WeightTrackingScreen({super.key, this.showBackButton = true});

  @override
  Widget build(BuildContext context) {
    final WeightTrackerController controller =
        Get.find<WeightTrackerController>();

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: CustomAppBar(
          title: 'weight_tracking'.tr,
          showBackButton: showBackButton,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 8.h),
            child: Obx(() {
              final current = controller.currentWeight.value;
              final goal = controller.goalWeight.value;
              final timeframe = controller.selectedTimeframe.value;
              final spots = controller.getSpots();
              final goalSpots = controller.getGoalSpots();
              final xLabels = controller.getXAxisLabels();
              final hasRecords = controller.weightHistory.isNotEmpty;
              final currentStr = hasRecords
                  ? '${current.toStringAsFixed(1)}${'unit_kg'.tr}'
                  : '00.0${'unit_kg'.tr}';
              final goalStr = hasRecords
                  ? '${goal.toStringAsFixed(1)}${'unit_kg'.tr}'
                  : '00.0${'unit_kg'.tr}';
              // Progress runs from the first logged weight to the goal.
              // Direction comes from where the current weight sits:
              // above the goal = losing, below = gaining.
              final double progressVal;
              final String toGoStr;
              final diff = current - goal;
              final reached = hasRecords && goal > 0 && diff.abs() < 0.05;
              if (!hasRecords || goal <= 0) {
                progressVal = 0.0;
                toGoStr = 'weight_to_go'.trParams({
                  'weight': '0.0 ${'unit_kg'.tr}',
                });
              } else if (reached) {
                progressVal = 1.0;
                toGoStr = 'goal_weight_achieved'.tr;
              } else {
                final losing = diff > 0;
                final start = controller.startWeight;
                final total = (start - goal).abs();
                final done = losing ? start - current : current - start;
                final startedOnRightSide = losing ? start > goal : start < goal;
                progressVal = startedOnRightSide && total > 0
                    ? (done / total).clamp(0.0, 1.0)
                    : 0.0;
                toGoStr =
                    (losing ? 'weight_more_to_lose' : 'weight_more_to_gain')
                        .trParams({
                          'weight':
                              '${diff.abs().toStringAsFixed(1)} ${'unit_kg'.tr}',
                        });
              }

              // Only show 100% once the goal is actually reached.
              final percentInt = (progressVal * 100).round();
              final percentStr = '${reached ? 100 : percentInt.clamp(0, 99)}%';

              const double calculatedMinY = 0.0;
              const double calculatedMaxY = 140.0;
              const double calculatedInterval = 20.0;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Weight Ring Summary Card
                  CustomCard(
                    borderRadius: 22.r,
                    padding: EdgeInsets.all(18.w),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Current Weight
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'current_weight_2'.tr,
                                style: TextStyle(
                                  color: AppPalette.textPrimary,
                                  fontSize: 14.sp,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: 2.h),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  currentStr,
                                  style: TextStyle(
                                    color: const Color(0xFF33D2AB),
                                    fontSize: 24.sp,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Center Ring Gauge
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 90.w,
                              height: 90.w,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  SizedBox(
                                    width: 80.w,
                                    height: 80.w,
                                    child: CustomPaint(
                                      painter: _GradientCircularProgressPainter(
                                        progress: progressVal,
                                        strokeWidth: 8.w,
                                        backgroundColor: AppPalette.surfaceMint,
                                      ),
                                    ),
                                  ),
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        percentStr,
                                        style: TextStyle(
                                          color: AppPalette.textPrimary,
                                          fontSize: 17.sp,
                                          fontFamily: 'Inter',
                                          fontWeight: FontWeight.w700,
                                          height: 1.2,
                                        ),
                                      ),
                                      Text(
                                        'of_goal'.tr,
                                        style: TextStyle(
                                          color: AppPalette.textPrimary,
                                          fontSize: 10.sp,
                                          fontFamily: 'Inter',
                                          fontWeight: FontWeight.w500,
                                          height: 1.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 4.h),
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: 130.w),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  toGoStr,
                                  style: TextStyle(
                                    color: reached
                                        ? const Color(0xFF08B289)
                                        : AppPalette.textPrimary,
                                    fontSize: 11.sp,
                                    fontFamily: 'Inter',
                                    fontWeight: reached
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                ),
                              ),
                            ),
                          ],
                        ),

                        // Goal Weight
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'goal_weight_2'.tr,
                                style: TextStyle(
                                  color: AppPalette.textPrimary,
                                  fontSize: 14.sp,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: 2.h),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerEnd,
                                child: Text(
                                  goalStr,
                                  style: TextStyle(
                                    color: const Color(0xFFF97316),
                                    fontSize: 24.sp,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w700,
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

                  // Add Weight CTA Button
                  CustomGradientButton(
                    text: 'add_weight'.tr,
                    leadingIcon: Icon(
                      CupertinoIcons.plus_circle,
                      color: Colors.white,
                      size: 18.sp,
                    ),
                    backgroundImage: AppAssets.btnRectangle,
                    onPressed: () => Get.toNamed(AppRoutes.addWeight),
                  ),
                  SizedBox(height: 16.h),

                  // Weight Progress Card with Chart
                  CustomCard(
                    borderRadius: 22.r,
                    padding: EdgeInsets.all(16.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header: Title & Timeframe Selector
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  'weight_progress'.tr,
                                  maxLines: 1,
                                  style: TextStyle(
                                    color: AppPalette.textPrimary,
                                    fontSize: 15.sp,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Container(
                                  padding: EdgeInsets.all(6.w),
                                  decoration: BoxDecoration(
                                    color: AppPalette.surfaceMint,
                                    borderRadius: BorderRadius.circular(10.r),
                                  ),

                                  child: Row(
                                    children: ['week', 'month', 'year'].map((
                                      tab,
                                    ) {
                                      final isSelected =
                                          timeframe.toLowerCase() == tab;
                                      return GestureDetector(
                                        onTap: () =>
                                            controller.setTimeframe(tab),
                                        child: Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 10.w,
                                            vertical: 4.h,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? AppPalette.surface
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              8.r,
                                            ),
                                            boxShadow: isSelected
                                                ? [
                                                    BoxShadow(
                                                      color: Colors.black
                                                          .withValues(
                                                            alpha: 0.04,
                                                          ),
                                                      blurRadius: 4.r,
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                          child: ConstrainedBox(
                                            constraints: BoxConstraints(
                                              minWidth: 37.w,
                                            ),
                                            child: Text(
                                              tab.tr,
                                              maxLines: 1,
                                              softWrap: false,
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 12.sp,
                                                fontWeight: FontWeight.w500,
                                                fontFamily: 'Inter',
                                                color: isSelected
                                                    ? const Color(0xFF33D2AB)
                                                    : AppPalette.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12.h),

                        // Legend row
                        Row(
                          children: [
                            _legendLineMarker(
                              color: const Color(0xFF2FD1A6),
                              dashed: false,
                            ),
                            SizedBox(width: 6.w),
                            Flexible(
                              child: Text(
                                'legend_your_weight'.tr,
                                style: TextStyle(
                                  color: AppPalette.textBody,
                                  fontSize: 11.sp,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            SizedBox(width: 16.w),
                            _legendLineMarker(
                              color: const Color(0xFFF97316),
                              dashed: true,
                            ),
                            SizedBox(width: 6.w),
                            Flexible(
                              child: Text(
                                'legend_goal'.trParams({'weight': goalStr}),
                                style: TextStyle(
                                  color: AppPalette.textBody,
                                  fontSize: 11.sp,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 22.h),

                        // FL Chart Container
                        _buildSlidableChart(
                          key: ValueKey(timeframe),
                          pointCount: xLabels.length,
                          chart: LineChart(
                            LineChartData(
                              clipData: const FlClipData.none(),
                              gridData: const FlGridData(show: false),
                              lineTouchData: const LineTouchData(
                                enabled: false,
                              ),
                              titlesData: FlTitlesData(
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 24.h,
                                    interval: 1,
                                    getTitlesWidget: (value, meta) {
                                      if (value != value.roundToDouble()) {
                                        return const SizedBox.shrink();
                                      }
                                      final index = value.toInt();
                                      if (index >= 0 &&
                                          index < xLabels.length) {
                                        return Padding(
                                          padding: EdgeInsets.only(top: 6.h),
                                          child: Text(
                                            xLabels[index],
                                            style: TextStyle(
                                              color: AppPalette.textSecondary,
                                              fontSize: 11.sp,
                                              fontFamily: 'Inter',
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        );
                                      }
                                      return const SizedBox.shrink();
                                    },
                                  ),
                                ),
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 28.w,
                                    interval: calculatedInterval,
                                    getTitlesWidget: (value, meta) {
                                      if (value < calculatedMinY ||
                                          value > 120.0) {
                                        return const SizedBox.shrink();
                                      }
                                      return Text(
                                        value.toInt().toString(),
                                        style: TextStyle(
                                          color: AppPalette.textSecondary,
                                          fontSize: 11.sp,
                                          fontFamily: 'Inter',
                                          fontWeight: FontWeight.w500,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                              ),
                              borderData: FlBorderData(
                                show: true,
                                border: Border(
                                  bottom: BorderSide(
                                    color: AppPalette.border,
                                    width: 1.w,
                                  ),
                                  left: BorderSide(
                                    color: AppPalette.border,
                                    width: 1.w,
                                  ),
                                ),
                              ),
                              minX: 0,
                              maxX: (xLabels.length - 1).toDouble(),
                              minY: calculatedMinY,
                              maxY: calculatedMaxY,
                              lineBarsData: spots.isEmpty
                                  ? []
                                  : [
                                      LineChartBarData(
                                        spots: spots,
                                        isCurved: spots.length > 1,
                                        curveSmoothness: 0.35,
                                        color: const Color(0xFF2FD1A6),
                                        barWidth: spots.length > 1 ? 2.2.w : 0,
                                        isStrokeCapRound: true,
                                        dotData: FlDotData(
                                          show: true,
                                          getDotPainter:
                                              (spot, percent, barData, index) {
                                                final isLast =
                                                    index == spots.length - 1;
                                                return _WeightDotPainter(
                                                  radius: 3.5.r,
                                                  dotColor: Colors.white,
                                                  strokeColor: const Color(
                                                    0xFF2FD1A6,
                                                  ),
                                                  strokeWidth: 2.w,
                                                  isLast: isLast,
                                                );
                                              },
                                        ),
                                        belowBarData: BarAreaData(
                                          show: true,
                                          gradient: LinearGradient(
                                            colors: [
                                              const Color(0xFF2FD1A6)
                                                  .withValues(alpha: 0.22),
                                              const Color(0xFF2FD1A6)
                                                  .withValues(alpha: 0.0),
                                            ],
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                          ),
                                        ),
                                      ),
                                      // Goal weight — dashed orange horizontal line
                                      if (goalSpots.isNotEmpty)
                                        LineChartBarData(
                                          spots: goalSpots,
                                          isCurved: false,
                                          color: const Color(0xFFF97316),
                                          barWidth: 1.8.w,
                                          isStrokeCapRound: false,
                                          dashArray: [6, 4],
                                          dotData: FlDotData(
                                            show: true,
                                            getDotPainter:
                                                (
                                                  spot,
                                                  percent,
                                                  barData,
                                                  index,
                                                ) {
                                                  return FlDotCirclePainter(
                                                    radius: 0,
                                                    color: Colors.transparent,
                                                    strokeWidth: 0,
                                                    strokeColor:
                                                        Colors.transparent,
                                                  );
                                                },
                                          ),
                                          belowBarData: BarAreaData(
                                            show: false,
                                          ),
                                        ),
                                    ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 24.h),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildSlidableChart({
    required Key key,
    required int pointCount,
    required Widget chart,
  }) {
    final double minSpacing = 68.w;
    return LayoutBuilder(
      builder: (context, constraints) {
        final double available = constraints.maxWidth;
        final double chartWidth = math.max(available, pointCount * minSpacing);
        final bool scrollable = chartWidth > available + 1;
        final Widget sized = Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: chartWidth,
            height: 250.h,
            child: Padding(
              // Room so the last dot / goal label isn't clipped at the edge.
              padding: EdgeInsets.only(right: scrollable ? 24.w : 0),
              child: chart,
            ),
          ),
        );
        if (!scrollable) return sized;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Directionality(
              textDirection: TextDirection.ltr,
              child: SingleChildScrollView(
                key: key,
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: sized,
              ),
            ),
            SizedBox(height: 8.h),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.swipe_rounded,
                    size: 14.sp,
                    color: AppPalette.textSecondary,
                  ),
                  SizedBox(width: 4.w),
                  Flexible(
                    child: Text(
                      'swipe_to_see_the_full_graph'.tr,
                      style: TextStyle(
                        color: AppPalette.textSecondary,
                        fontSize: 10.sp,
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
        );
      },
    );
  }

  Widget _legendLineMarker({required Color color, required bool dashed}) {
    return SizedBox(
      width: 24.w,
      height: 10.w,
      child: CustomPaint(
        painter: _LegendMarkerPainter(color: color, dashed: dashed),
      ),
    );
  }
}

class _GradientCircularProgressPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color backgroundColor;

  const _GradientCircularProgressPainter({
    required this.progress,
    required this.strokeWidth,
    required this.backgroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // 1. Draw full background circular track
    final trackPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..isAntiAlias = true;

    canvas.drawCircle(center, radius, trackPaint);

    // 2. Draw active gradient progress arc
    if (progress > 0) {
      final startAngle = 130 * (math.pi / 180);
      final sweepAngle = (progress * 2 * math.pi).clamp(0.0, 2 * math.pi);

      final progressPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment(0.8, -0.6),
          end: Alignment(-0.8, 0.7),
          colors: [
            const Color(0xFF33D2AB), // Vibrant mint at top-right
            Color(0xFF20BC9A), // Teal
            Color(0xFF0F8C74), // Deep teal
            Color(0xFF025848), // Dark forest teal at bottom-left
          ],
          stops: [0.0, 0.35, 0.70, 1.0],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;

      if (progress >= 1.0) {
        canvas.drawCircle(center, radius, progressPaint);
      } else {
        canvas.drawArc(rect, startAngle, sweepAngle, false, progressPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GradientCircularProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}

class _WeightDotPainter extends FlDotPainter {
  final double radius;
  final Color dotColor;
  final Color strokeColor;
  final double strokeWidth;
  final bool isLast;

  _WeightDotPainter({
    required this.radius,
    required this.dotColor,
    required this.strokeColor,
    required this.strokeWidth,
    required this.isLast,
  });

  @override
  void draw(Canvas canvas, FlSpot spot, Offset offset) {
    // 1. Draw the circle dot
    final fillPaint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(offset, radius, fillPaint);
    canvas.drawCircle(offset, radius, strokePaint);

    // 2. Draw label above the dot
    final valueStr = spot.y.toStringAsFixed(1);

    final isNearTop = offset.dy < 10.0;
    final textY = isNearTop ? offset.dy + 10.0 : offset.dy - 14.0;

    // Draw normal floating text above dot
    final textPainter = TextPainter(
      text: TextSpan(
        text: valueStr,
        style: TextStyle(
          color: AppPalette.textPrimary,
          fontSize: 9.0.sp,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(
      canvas,
      Offset(offset.dx - (textPainter.width / 2), textY),
    );
  }

  @override
  Size getSize(FlSpot spot) => Size(radius * 2, radius * 2);

  @override
  Color get mainColor => strokeColor;

  @override
  List<Object?> get props => [
    radius,
    dotColor,
    strokeColor,
    strokeWidth,
    isLast,
  ];

  @override
  FlDotPainter lerp(FlDotPainter a, FlDotPainter b, double t) => b;
}

class _LegendMarkerPainter extends CustomPainter {
  final Color color;
  final bool dashed;

  const _LegendMarkerPainter({required this.color, required this.dashed});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    if (dashed) {
      double x = 0;
      while (x < size.width) {
        canvas.drawLine(
          Offset(x, y),
          Offset((x + 4).clamp(0, size.width), y),
          paint,
        );
        x += 7;
      }
    } else {
      // Same marker as the chart: white dot with a coloured ring.
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      final c = Offset(size.width / 2, y);
      canvas.drawCircle(c, 3.5, Paint()..color = Colors.white);
      canvas.drawCircle(
        c,
        3.5,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LegendMarkerPainter old) =>
      old.color != color || old.dashed != dashed;
}
