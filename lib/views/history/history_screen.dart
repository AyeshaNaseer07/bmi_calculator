import 'package:bmi_calculator/core/constants/app_assets.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/utils/rtl.dart';

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../controllers/bmi_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../data/models/bmi_record_model.dart';
import '../widgets/app_background.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/custom_card.dart';
import 'widgets/calendar_bottom_sheet.dart';
import '../../core/theme/app_palette.dart';
import '../../controllers/app_controller.dart';
import '../widgets/cta_arrow_lottie.dart';

enum HistorySortOption {
  newest('newest_first_date'),
  oldest('oldest_first_date'),
  bmiHighest('highest_bmi'),
  bmiLowest('lowest_bmi');

  final String _labelKey;
  const HistorySortOption(this._labelKey);

  String get label => _labelKey.tr;
}

class HistoryScreen extends StatefulWidget {
  /// False when shown as a bottom-nav tab, which has nothing to go back to.
  final bool showBackButton;

  const HistoryScreen({super.key, this.showBackButton = true});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  // Header buttons match the calendar icon asset (translucent teal circle).
  static const Color _headerButtonFill = Color(0x3634D0AD);
  static const Color _headerButtonIcon = Color(0xFF003A29);

  DateTime? _selectedDate;
  HistorySortOption _currentSort = HistorySortOption.newest;
  bool _isSelectionMode = false;
  final Set<String> _selectedRecordIds = <String>{};

  void _openCalendar(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CalendarBottomSheet(
        selectedDate: _selectedDate,
        onDateSelected: (date) {
          setState(() => _selectedDate = date);
        },
      ),
    );
  }

  void _confirmDeleteSingle(BuildContext context, BMIRecord record) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        backgroundColor: AppPalette.surface,
        title: Text(
          'delete_record_2'.tr,
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w700,
            color: AppPalette.textPrimary,
            fontFamily: 'Inter',
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        content: Text(
          'delete_record_confirm'.trParams({
            'date': DateFormat('dd MMM yyyy').format(record.date),
          }),
          style: TextStyle(
            fontSize: 13.sp,
            color: AppPalette.textSecondary,
            fontFamily: 'Inter',
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        actionsPadding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    side: BorderSide(color: AppPalette.border),
                    padding: EdgeInsets.symmetric(vertical: 10.h),
                  ),
                  child: Text(
                    'cancel'.tr,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: AppPalette.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    final bmiController = Get.find<BMIController>();
                    bmiController.deleteRecord(record.id);
                    setState(() {
                      _selectedRecordIds.remove(record.id);
                      if (bmiController.bmiHistory.isEmpty) {
                        _isSelectionMode = false;
                      }
                    });
                    Get.snackbar(
                      'deleted'.tr,
                      'record_deleted_successfully'.tr,
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: AppPalette.textPrimary,
                      colorText: Colors.white,
                      duration: const Duration(seconds: 2),
                      margin: EdgeInsets.all(16.w),
                      borderRadius: 12.r,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF09B389),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    padding: EdgeInsets.symmetric(vertical: 10.h),
                  ),
                  child: Text(
                    'delete'.tr,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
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
    );
  }

  void _confirmDeleteSelected(BuildContext context) {
    final count = _selectedRecordIds.length;
    if (count == 0) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        backgroundColor: AppPalette.surface,
        title: Text(
          'delete_records'.tr,
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w700,
            color: AppPalette.textPrimary,
            fontFamily: 'Inter',
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        content: Text(
          (count > 1
                  ? 'delete_records_confirm_many'
                  : 'delete_records_confirm_one')
              .trParams({'count': '$count'}),
          style: TextStyle(
            fontSize: 13.sp,
            color: AppPalette.textSecondary,
            fontFamily: 'Inter',
          ),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        actionsPadding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    side: BorderSide(color: AppPalette.border),
                    padding: EdgeInsets.symmetric(vertical: 10.h),
                  ),
                  child: Text(
                    'cancel'.tr,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: AppPalette.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    final bmiController = Get.find<BMIController>();
                    bmiController.deleteMultipleRecords(_selectedRecordIds);
                    setState(() {
                      _selectedRecordIds.clear();
                      _isSelectionMode = false;
                    });
                    Get.snackbar(
                      'deleted'.tr,
                      (count > 1
                              ? 'records_deleted_many'
                              : 'records_deleted_one')
                          .trParams({'count': '$count'}),
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: AppPalette.textPrimary,
                      colorText: Colors.white,
                      duration: const Duration(seconds: 2),
                      margin: EdgeInsets.all(16.w),
                      borderRadius: 12.r,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF09B389),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    padding: EdgeInsets.symmetric(vertical: 10.h),
                  ),
                  child: Text(
                    'delete'.tr,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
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
    );
  }

  void _showSortOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: AppPalette.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 28.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40.w,
                height: 4.h,
                margin: EdgeInsets.only(bottom: 16.h),
                decoration: BoxDecoration(
                  color: AppPalette.border,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'sort_bmi_history'.tr,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: AppPalette.textPrimary,
                      fontFamily: 'Inter',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_currentSort != HistorySortOption.newest)
                  TextButton(
                    onPressed: () {
                      setState(() => _currentSort = HistorySortOption.newest);
                      Navigator.pop(ctx);
                    },
                    child: Text(
                      'reset'.tr,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF09B389),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
            SizedBox(height: 12.h),
            ...HistorySortOption.values.map((option) {
              final isSelected = _currentSort == option;
              return GestureDetector(
                onTap: () {
                  setState(() => _currentSort = option);
                  Navigator.pop(ctx);
                },
                child: Container(
                  margin: EdgeInsets.only(bottom: 8.h),
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 12.h,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppPalette.surfaceMint
                        : AppPalette.surfaceMuted,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF09B389)
                          : AppPalette.border,
                      width: 1.w,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          option.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? const Color(0xFF0F766E)
                                : AppPalette.textPrimary,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ),
                      if (isSelected)
                        Icon(
                          Icons.check_circle_rounded,
                          color: const Color(0xFF09B389),
                          size: 18.sp,
                        ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final BMIController bmiController = Get.find<BMIController>();

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: CustomAppBar(
          title: 'history'.tr,
          showBackButton: widget.showBackButton,
        ),
        body: SafeArea(
          child: Obx(() {
            final allRecords = bmiController.bmiHistory;
            final hasRecords = allRecords.isNotEmpty;

            // Apply Date Filter
            List<BMIRecord> displayedRecords = List<BMIRecord>.from(allRecords);
            if (_selectedDate != null) {
              displayedRecords = displayedRecords
                  .where(
                    (r) =>
                        r.date.year == _selectedDate!.year &&
                        r.date.month == _selectedDate!.month &&
                        r.date.day == _selectedDate!.day,
                  )
                  .toList();
            }

            // Apply Sorting
            switch (_currentSort) {
              case HistorySortOption.newest:
                displayedRecords.sort((a, b) => b.date.compareTo(a.date));
                break;
              case HistorySortOption.oldest:
                displayedRecords.sort((a, b) => a.date.compareTo(b.date));
                break;
              case HistorySortOption.bmiHighest:
                displayedRecords.sort(
                  (a, b) => b.bmiValue.compareTo(a.bmiValue),
                );
                break;
              case HistorySortOption.bmiLowest:
                displayedRecords.sort(
                  (a, b) => a.bmiValue.compareTo(b.bmiValue),
                );
                break;
            }

            if (!hasRecords) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 8.h),
                child: _buildEmptyHistorySection(),
              );
            }

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 8.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasRecords) ...[
                    CustomCard(
                      borderRadius: 24,
                      padding: EdgeInsets.zero,
                      shadows: [
                        BoxShadow(
                          color: const Color(0x2E33D2AB),
                          blurRadius: 18.r,
                          offset: Offset(0, 6.h),
                        ),
                        BoxShadow(
                          color: const Color(0x1433D2AB),
                          blurRadius: 4.r,
                        ),
                      ],
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24.r),
                        child: Column(
                          children: [
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                14.w,
                                14.h,
                                10.w,
                                12.h,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Image.asset(
                                    AppAssets.historyUp,
                                    width: 34.w,
                                    height: 34.w,
                                  ),
                                  SizedBox(width: 10.w),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'your_progress'.tr,
                                          style: TextStyle(
                                            color: AppPalette.textPrimary,
                                            fontSize: 16.sp,
                                            fontFamily: 'Inter',
                                            fontWeight: FontWeight.w700,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        SizedBox(height: 4.h),
                                        Text(
                                          'keep_tracking_to_reach_your_health'
                                              .tr,
                                          style: TextStyle(
                                            color: AppPalette.textPrimary
                                                .withValues(alpha: 0.7),
                                            fontSize: 11.5.sp,
                                            fontFamily: 'Inter',
                                            fontWeight: FontWeight.w400,
                                            height: 1.3,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  // Graphic clipboard
                                  SizedBox(
                                    width: 110.w,
                                    height: 96.h,
                                    child: OverflowBox(
                                      maxWidth: 190.w,
                                      maxHeight: 190.h,
                                      child: Image.asset(
                                        AppAssets.historyIcon,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.symmetric(
                                vertical: 12.h,
                                horizontal: 6.w,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    AppPalette.surfaceMint,
                                    AppPalette.surfaceMintDeep,
                                  ],
                                ),
                                border: Border(
                                  top: BorderSide(color: AppPalette.mintBorder),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _buildSummaryItem(
                                      label: 'records'.tr,
                                      value: '${allRecords.length}',
                                      subtitle: 'total'.tr,
                                    ),
                                  ),
                                  _buildDivider(),
                                  Expanded(
                                    child: _buildSummaryItem(
                                      label: 'bmi_label'.tr,
                                      value: allRecords.first.bmiValue
                                          .toStringAsFixed(1),
                                      subtitle: allRecords.first.category.label,
                                    ),
                                  ),
                                  _buildDivider(),
                                  Expanded(
                                    child: _buildSummaryItem(
                                      label: 'latest'.tr,
                                      value: allRecords.first.bmiValue
                                          .toStringAsFixed(1),
                                      subtitle: _getLatestSubtitle(
                                        allRecords.first.date,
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
                    SizedBox(height: 16.h),

                    // BMI History Header with Selection / Actions
                    if (_isSelectionMode)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 8.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppPalette.surfaceMuted,
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Select All Checkbox & Label
                            Flexible(
                              child: GestureDetector(
                                onTap: () {
                                  final allSelected =
                                      displayedRecords.isNotEmpty &&
                                      displayedRecords.every(
                                        (r) =>
                                            _selectedRecordIds.contains(r.id),
                                      );
                                  setState(() {
                                    if (allSelected) {
                                      _selectedRecordIds.clear();
                                    } else {
                                      _selectedRecordIds.addAll(
                                        displayedRecords.map((r) => r.id),
                                      );
                                    }
                                  });
                                },
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 22.w,
                                      height: 22.w,
                                      decoration: BoxDecoration(
                                        color:
                                            (displayedRecords.isNotEmpty &&
                                                displayedRecords.every(
                                                  (r) => _selectedRecordIds
                                                      .contains(r.id),
                                                ))
                                            ? const Color(0xFF09B389)
                                            : AppPalette.surface,
                                        borderRadius: BorderRadius.circular(
                                          6.r,
                                        ),
                                        border: Border.all(
                                          color:
                                              (displayedRecords.isNotEmpty &&
                                                  displayedRecords.every(
                                                    (r) => _selectedRecordIds
                                                        .contains(r.id),
                                                  ))
                                              ? const Color(0xFF09B389)
                                              : AppPalette.border,
                                          width: 1.5.w,
                                        ),
                                      ),
                                      child:
                                          (displayedRecords.isNotEmpty &&
                                              displayedRecords.every(
                                                (r) => _selectedRecordIds
                                                    .contains(r.id),
                                              ))
                                          ? Icon(
                                              Icons.check,
                                              size: 14.sp,
                                              color: Colors.white,
                                            )
                                          : null,
                                    ),
                                    SizedBox(width: 8.w),
                                    Flexible(
                                      child: Text(
                                        'select_all'.tr,
                                        style: TextStyle(
                                          color: AppPalette.textPrimary,
                                          fontSize: 13.sp,
                                          fontFamily: 'Inter',
                                          fontWeight: FontWeight.w700,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (_selectedRecordIds.isNotEmpty) ...[
                                      SizedBox(width: 6.w),
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 6.w,
                                          vertical: 2.h,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF09B389),
                                          borderRadius: BorderRadius.circular(
                                            10.r,
                                          ),
                                        ),
                                        child: Text(
                                          '${_selectedRecordIds.length}',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10.sp,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(width: 8.w),

                            // Actions: Delete and Cancel
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GestureDetector(
                                  onTap: _selectedRecordIds.isNotEmpty
                                      ? () => _confirmDeleteSelected(context)
                                      : null,
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12.w,
                                      vertical: 6.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _selectedRecordIds.isNotEmpty
                                          ? const Color(0xFF09B389)
                                          : AppPalette.border.withValues(
                                              alpha: 0.99,
                                            ),
                                      borderRadius: BorderRadius.circular(8.r),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          CupertinoIcons.trash,
                                          size: 13.sp,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 4.w),
                                        Flexible(
                                          child: Text(
                                            'delete'.tr,
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12.sp,
                                              fontWeight: FontWeight.w700,
                                              fontFamily: 'Inter',
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _isSelectionMode = false;
                                      _selectedRecordIds.clear();
                                    });
                                  },
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10.w,
                                      vertical: 6.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppPalette.surface,
                                      borderRadius: BorderRadius.circular(8.r),
                                      border: Border.all(
                                        color: AppPalette.border,
                                      ),
                                    ),
                                    child: Text(
                                      'cancel'.tr,
                                      style: TextStyle(
                                        color: AppPalette.textSecondary,
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.w600,
                                        fontFamily: 'Inter',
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
                      )
                    else
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              'bmi_history'.tr,
                              style: TextStyle(
                                color: AppPalette.textPrimary,
                                fontSize: 16.sp,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Selection / Delete mode button
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _isSelectionMode = true;
                                    _selectedRecordIds.clear();
                                  });
                                },
                                child: Container(
                                  width: 32.w,
                                  height: 32.w,
                                  decoration: const BoxDecoration(
                                    color: _headerButtonFill,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Icon(
                                      CupertinoIcons.trash,
                                      size: 15.sp,
                                      color: _headerButtonIcon,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 8.w),

                              // Sort action button
                              GestureDetector(
                                onTap: () => _showSortOptions(context),
                                child: Container(
                                  width: 32.w,
                                  height: 32.w,
                                  decoration: BoxDecoration(
                                    color: _headerButtonFill,
                                    shape: BoxShape.circle,
                                    // Ring marks a non-default sort.
                                    border:
                                        _currentSort != HistorySortOption.newest
                                        ? Border.all(
                                            color: const Color(0xFF09B389),
                                            width: 1.2.w,
                                          )
                                        : null,
                                  ),
                                  child: Center(
                                    child: Icon(
                                      Icons.sort_rounded,
                                      size: 17.sp,
                                      color: _headerButtonIcon,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 8.w),

                              // Calendar filter button with active dot indicator
                              GestureDetector(
                                onTap: () => _openCalendar(context),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Image.asset(
                                      AppAssets.historyCalander,
                                      width: 32.w,
                                      height: 32.w,
                                    ),
                                    if (_selectedDate != null)
                                      Positioned(
                                        top: -1.h,
                                        right: -1.w,
                                        child: Container(
                                          width: 9.w,
                                          height: 9.w,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF09B389),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 1.5.w,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                    // Active Date Filter Chip
                    if (_selectedDate != null) ...[
                      SizedBox(height: 10.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppPalette.surfaceMint,
                          borderRadius: BorderRadius.circular(8.r),
                          border: Border.all(
                            color: AppPalette.mintBorder,
                            width: 1.w,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.calendar,
                              size: 13.sp,
                              color: const Color(0xFF0F766E),
                            ),
                            SizedBox(width: 6.w),
                            Flexible(
                              child: Text(
                                'date_filter'.trParams({
                                  'date': DateFormat('dd MMM yyyy')
                                      .format(_selectedDate!),
                                }),
                                style: TextStyle(
                                  color: const Color(0xFF0F766E),
                                  fontSize: 12.sp,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            SizedBox(width: 8.w),
                            GestureDetector(
                              onTap: () => setState(() => _selectedDate = null),
                              child: Container(
                                padding: EdgeInsets.all(2.r),
                                decoration: BoxDecoration(
                                  color: AppPalette.surface,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 12.sp,
                                  color: const Color(0xFF0F766E),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    SizedBox(height: 12.h),

                    // List of Records or Filtered Empty State
                    if (displayedRecords.isNotEmpty)
                      _buildRecordsGroup(displayedRecords)
                    else
                      _buildNoFilterResultsSection(),
                  ],

                  SizedBox(height: 24.h),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildNoFilterResultsSection() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 24.h, horizontal: 16.w),
      margin: EdgeInsets.only(top: 8.h),
      decoration: BoxDecoration(
        color: AppPalette.surfaceMuted,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        children: [
          Icon(
            CupertinoIcons.calendar_today,
            size: 36.sp,
            color: AppPalette.textMuted,
          ),
          SizedBox(height: 10.h),
          Text(
            'no_records_for_this_date'.tr,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              color: AppPalette.textPrimary,
              fontFamily: 'Inter',
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 4.h),
          Text(
            _selectedDate != null
                ? DateFormat('EEEE, dd MMMM yyyy').format(_selectedDate!)
                : '',
            style: TextStyle(
              fontSize: 12.sp,
              color: AppPalette.textSecondary,
              fontFamily: 'Inter',
            ),
          ),
          SizedBox(height: 14.h),
          GestureDetector(
            onTap: () => setState(() => _selectedDate = null),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: const Color(0xFF09B389),
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Text(
                'show_all_records'.tr,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  fontFamily: 'Inter',
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// All rows share one rounded mint card, separated by thin dividers.
  Widget _buildRecordsGroup(List<BMIRecord> records) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppPalette.surfaceMint, AppPalette.surfaceMintDeep],
        ),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppPalette.mintBorder, width: 1.w),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.r),
        child: Column(
          children: [
            for (var i = 0; i < records.length; i++) ...[
              if (i > 0) Container(height: 1, color: AppPalette.mintBorder),
              _buildHistoryRow(records[i]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryRow(BMIRecord record) {
    final isSelected = _selectedRecordIds.contains(record.id);
    final dayStr = DateFormat('dd').format(record.date);
    final monthYearStr = DateFormat('MMM yyyy').format(record.date);
    final statusColor = record.category.color;
    final weightParts = record.weightDisplay.split(' ');
    final labelStyle = TextStyle(
      color: AppPalette.textPrimary,
      fontSize: 12.sp,
      fontFamily: 'Inter',
      fontWeight: FontWeight.w500,
    );

    final rowContent = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (_isSelectionMode) {
          setState(() {
            if (isSelected) {
              _selectedRecordIds.remove(record.id);
            } else {
              _selectedRecordIds.add(record.id);
            }
          });
        }
      },
      onLongPress: () {
        if (!_isSelectionMode) {
          setState(() {
            _isSelectionMode = true;
            _selectedRecordIds.add(record.id);
          });
        }
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 11.h),
        color: isSelected
            ? const Color(0xFF09B389).withValues(alpha: 0.12)
            : Colors.transparent,
        child: Row(
          children: [
            // Selection Checkbox
            if (_isSelectionMode) ...[
              Container(
                width: 20.w,
                height: 20.w,
                margin: EdgeInsetsDirectional.only(end: 8.w),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF09B389)
                      : AppPalette.surface,
                  borderRadius: BorderRadius.circular(6.r),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF09B389)
                        : AppPalette.border,
                    width: 1.5.w,
                  ),
                ),
                child: isSelected
                    ? Icon(Icons.check, size: 14.sp, color: Colors.white)
                    : null,
              ),
            ],

            // Date column
            SizedBox(
              width: 52.w,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    dayStr,
                    style: TextStyle(
                      color: const Color(0xFF09B389),
                      fontSize: 20.sp,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    monthYearStr,
                    style: TextStyle(
                      color: AppPalette.textPrimary.withValues(alpha: 0.5),
                      fontSize: 9.sp,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w500,
                      height: 1.1,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'bmi_label'.tr,
                    style: labelStyle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    record.bmiValue.toStringAsFixed(1),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 15.sp,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),

            // Weight value column
            Expanded(
              flex: 3,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'weight'.tr,
                    style: labelStyle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 4.h),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text.rich(
                      TextSpan(
                        text: weightParts.first,
                        children: [
                          if (weightParts.length > 1)
                            TextSpan(
                              text: weightParts.last,
                              style: TextStyle(fontSize: 11.sp),
                            ),
                        ],
                      ),
                      maxLines: 1,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 15.sp,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Status label
            Expanded(
              flex: 3,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    record.category.label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
              ),
            ),

            if (!_isSelectionMode)
              GestureDetector(
                onTap: () => _confirmDeleteSingle(context, record),
                child: Padding(
                  padding: EdgeInsets.all(4.r),
                  child: Icon(
                    CupertinoIcons.trash,
                    size: 15.sp,
                    color: AppPalette.textMuted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    if (_isSelectionMode) return rowContent;
    return Dismissible(
      key: Key(record.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        _confirmDeleteSingle(context, record);
        return false;
      },
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: EdgeInsetsDirectional.only(end: 20.w),
        color: const Color(0xFFEF4444),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(CupertinoIcons.trash, color: Colors.white, size: 20.sp),
            SizedBox(width: 6.w),
            Flexible(
              child: Text(
                'delete'.tr,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.sp,
                  fontFamily: 'Inter',
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      child: rowContent,
    );
  }

  Widget _buildSummaryItem({
    required String label,
    required String value,
    required String subtitle,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppPalette.textPrimary,
            fontSize: 13.sp,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          value,
          style: TextStyle(
            color: const Color(0xFF09B389),
            fontSize: 20.sp,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 1.h),
        Text(
          subtitle,
          style: TextStyle(
            color: AppPalette.textPrimary.withValues(alpha: .5),
            fontSize: 9.sp,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(height: 40.h, width: 1.w, color: AppPalette.mintBorder);
  }

  String _getLatestSubtitle(DateTime date) {
    final now = DateTime.now();
    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return 'today'.tr;
    }
    return DateFormat('MMM d').format(date);
  }

  Widget _buildEmptyHistorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Unlock Premium Banner
        Obx(
          () => Get.find<AppController>().isPremium.value
              ? const SizedBox.shrink()
              : Column(
                  children: [
                    _buildPremiumBanner(),
                    SizedBox(height: 18.h),
                  ],
                ),
        ),
        // Top empty card with clipboard graphic
        CustomCard(
          borderRadius: 22,
          padding: EdgeInsets.zero,
          // Soft mint glow all round, a little deeper under the card.
          shadows: [
            BoxShadow(
              color: const Color(0x3333D2AB),
              blurRadius: 18.r,
              offset: Offset(0, 4.h),
            ),
            BoxShadow(
              color: const Color(0x1F33D2AB),
              blurRadius: 4.r,
              offset: Offset.zero,
            ),
          ],
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22.r),
            child: Stack(
              children: [
                // BMI illustration, anchored to the end corner (bottom-right, or bottom-left in right-to-left languages, where the text starts from the right).
                PositionedDirectional(
                  end: -30.w,
                  bottom: -50,
                  child: MirrorOnRtl(
                    child: Image.asset(
                      AppAssets.historyIcon,
                      width: 200.w,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 20.h),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Image.asset(
                        AppAssets.historyRestart,
                        width: 34.w,
                        height: 34.w,
                        fit: BoxFit.contain,
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'no_records_yet'.tr,
                              style: TextStyle(
                                fontSize: 17.sp,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              'calculate_your_bmi_to_see_your'.tr,
                              style: TextStyle(
                                fontSize: 12.sp,
                                color: AppColors.textLight,
                                height: 1.35,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 18.h),
                            GestureDetector(
                              onTap: () => Get.toNamed(AppRoutes.bmiCalculator),
                              child: Container(
                                width: 117.w,
                                height: 38.h,
                                decoration: ShapeDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment(0.50, 0.00),
                                    end: Alignment(0.50, 1.00),
                                    colors: [
                                      const Color(0xFF33D2AB),
                                      Color(0xFF00946F),
                                    ],
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8.r),
                                  ),
                                ),
                                padding: EdgeInsets.symmetric(horizontal: 8.w),
                                alignment: Alignment.center,
                                // Fixed-width button: long translations
                                // shrink to fit instead of being cut off.
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'calculate_bmi'.tr,
                                    style: TextStyle(
                                      fontSize: 13.sp,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                    maxLines: 1,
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
              ],
            ),
          ),
        ),
        SizedBox(height: 12.h),

        // About History Section
        Text(
          'about_history'.tr,
          style: _sectionTitleStyle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        SizedBox(height: 12.h),
        Container(
          width: double.infinity,
          padding: EdgeInsetsDirectional.fromSTEB(14.w, 14.h, 16.w, 14.h),
          decoration: BoxDecoration(
            color: AppPalette.surfaceMint,
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: Row(
            children: [
              Image.asset(AppAssets.up, width: 30.w, height: 30.w),
              SizedBox(width: 14.w),
              Expanded(
                child: Text(
                  'your_bmi_history_helps_you_understand'.tr,
                  style: TextStyle(
                    color: AppPalette.textSecondary,
                    fontSize: 11.5.sp,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 12.h),

        // What you'll see here Section
        Text(
          'what_youll_see_here'.tr,
          style: _sectionTitleStyle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        SizedBox(height: 14.h),
        _buildFeatureItem(
          icon: Icons.trending_up,
          title: 'bmi_label'.tr,
          subtitle: 'see_how_your_bmi_changes_over'.tr,
        ),
        SizedBox(height: 16.h),
        _buildFeatureItem(
          icon: Icons.shopping_bag_outlined,
          title: 'weight_records'.tr,
          subtitle: 'track_your_weight_history'.tr,
        ),
        SizedBox(height: 16.h),
        _buildFeatureItem(
          icon: Icons.flag_outlined,
          title: 'goal_progress'.tr,
          subtitle: 'monitor_your_progress_towards_your_goals'.tr,
        ),
      ],
    );
  }

  Widget _buildPremiumBanner() {
    return GestureDetector(
      onTap: () => Get.toNamed(AppRoutes.paywall),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0F766E),
              Color(0xFF00946F),
              const Color(0xFF33D2AB),
            ],
          ),
          borderRadius: BorderRadius.circular(24.r),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF09B389).withValues(alpha: 0.35),
              blurRadius: 18.r,
              offset: Offset(0, 8.h),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24.r),
          child: Stack(
            children: [
              PositionedDirectional(
                end: -28.w,
                top: -34.h,
                child: _buildBannerCircle(120.w, 0.10),
              ),
              PositionedDirectional(
                end: 56.w,
                bottom: -46.h,
                child: _buildBannerCircle(96.w, 0.07),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(8.w, 18.h, 8.w, 18.h),
                child: Row(
                  children: [
                    Container(
                      width: 46.w,
                      height: 46.w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFFFE08A), Color(0xFFFFB800)],
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.7),
                          width: 1.5.w,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 8.r,
                            offset: Offset(0, 3.h),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.workspace_premium_rounded,
                        color: Colors.white,
                        size: 26.sp,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'unlock_premium'.tr,
                            style: TextStyle(
                              color: Colors.white,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w800,
                              fontSize: 15.sp,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 3.h),
                          Text(
                            'get_advanced_insights_reports_more'.tr,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontFamily: 'Inter',
                              fontSize: 10.5.sp,
                              height: 1.3,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 6.w,
                        vertical: 9.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppPalette.surface,
                        borderRadius: BorderRadius.circular(20.r),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 8.r,
                            offset: Offset(0, 3.h),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              'go_premium'.tr,
                              style: TextStyle(
                                color: const Color(0xFF00946F),
                                fontFamily: 'Inter',
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w800,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(width: 2.w),
                          CtaArrowLottie(
                            size: 20.w,
                            color: const Color(0xFF00946F),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBannerCircle(double size, double alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
      ),
    );
  }

  TextStyle get _sectionTitleStyle => TextStyle(
    color: AppPalette.textPrimary,
    fontSize: 16.sp,
    fontFamily: 'Inter',
    fontWeight: FontWeight.w700,
  );

  Widget _buildFeatureItem({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsetsDirectional.fromSTEB(12.w, 12.h, 14.w, 12.h),
      decoration: BoxDecoration(
        color: AppPalette.surfaceMintDeep,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Row(
        children: [
          Container(
            width: 34.w,
            height: 34.w,
            decoration: BoxDecoration(
              color: AppPalette.surface,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: const Color(0xFF09B389), size: 18.sp),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppPalette.textPrimary,
                    fontSize: 13.5.sp,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 3.h),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: AppPalette.textPrimary,
                    fontSize: 12.sp,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
