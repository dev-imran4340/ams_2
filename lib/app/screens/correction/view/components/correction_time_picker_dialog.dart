import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/utils/app_colors.dart';
import '../../../../core/utils/app_spaces.dart';
import '../../../../core/utils/app_text_styles.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../controller/correction_controller.dart';

/// Custom AMS 2 Time Picker Dialog for Attendance Correction.
/// When [restrictToCurrentTime] is true (i.e. selected date is today),
/// hours, minutes, and AM/PM periods strictly exclude any time after
/// the current local time (`TimeOfDay.now()`).
class CorrectionTimePickerDialog extends StatefulWidget {
  final TimeOfDay initialTime;
  final bool restrictToCurrentTime;

  const CorrectionTimePickerDialog({
    super.key,
    required this.initialTime,
    required this.restrictToCurrentTime,
  });

  /// Convenience helper to display the dialog and return the picked [TimeOfDay].
  static Future<TimeOfDay?> show(
    BuildContext context, {
    required TimeOfDay initialTime,
    required bool restrictToCurrentTime,
  }) {
    return showDialog<TimeOfDay>(
      context: context,
      barrierDismissible: true,
      builder: (_) => CorrectionTimePickerDialog(
        initialTime: initialTime,
        restrictToCurrentTime: restrictToCurrentTime,
      ),
    );
  }

  @override
  State<CorrectionTimePickerDialog> createState() =>
      _CorrectionTimePickerDialogState();
}

class _CorrectionTimePickerDialogState
    extends State<CorrectionTimePickerDialog> {
  static const List<int> _allHours12 = [
    12,
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    8,
    9,
    10,
    11,
  ];

  late TimeOfDay? _maxTime;
  late DayPeriod _selectedPeriod;
  late int _selectedHour12;
  late int _selectedMinute;

  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;
  late FixedExtentScrollController _periodController;

  Timer? _clockSyncTimer;
  bool _isSyncingWheels = false;

  @override
  void initState() {
    super.initState();
    _maxTime = widget.restrictToCurrentTime ? TimeOfDay.now() : null;

    final clamped = _clampToMax(widget.initialTime, _maxTime);
    _selectedPeriod = clamped.period;
    _selectedHour12 = clamped.hourOfPeriod == 0 ? 12 : clamped.hourOfPeriod;
    _selectedMinute = clamped.minute;

    final periods = _availablePeriods();
    final hours = _availableHours(_selectedPeriod);
    final minutes = _availableMinutes(_selectedPeriod, _selectedHour12);

    final periodIdx = periods.indexOf(_selectedPeriod).clamp(0, periods.length - 1);
    final hourIdx = hours.indexOf(_selectedHour12).clamp(0, hours.length - 1);
    final minuteIdx = minutes.indexOf(_selectedMinute).clamp(0, minutes.length - 1);

    _periodController = FixedExtentScrollController(initialItem: periodIdx);
    _hourController = FixedExtentScrollController(initialItem: hourIdx);
    _minuteController = FixedExtentScrollController(initialItem: minuteIdx);

    // Keep maxTime live if the minute rolls forward while the dialog is open
    if (widget.restrictToCurrentTime) {
      _clockSyncTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        final now = TimeOfDay.now();
        if (_maxTime == null ||
            now.hour != _maxTime!.hour ||
            now.minute != _maxTime!.minute) {
          if (mounted) {
            setState(() {
              _maxTime = now;
            });
          }
        }
      });
    }
  }

  @override
  void dispose() {
    _clockSyncTimer?.cancel();
    _hourController.dispose();
    _minuteController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  static int _toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  static int _toHour24(int hour12, DayPeriod period) {
    if (period == DayPeriod.am) {
      return hour12 == 12 ? 0 : hour12;
    }
    return hour12 == 12 ? 12 : hour12 + 12;
  }

  static TimeOfDay _clampToMax(TimeOfDay time, TimeOfDay? maxTime) {
    if (maxTime == null) return time;
    return _toMinutes(time) > _toMinutes(maxTime) ? maxTime : time;
  }

  List<DayPeriod> _availablePeriods() {
    final max = _maxTime;
    if (max == null || max.hour >= 12) {
      return const [DayPeriod.am, DayPeriod.pm];
    }
    return const [DayPeriod.am];
  }

  List<int> _availableHours(DayPeriod period) {
    final max = _maxTime;
    if (max == null) return _allHours12;
    return _allHours12
        .where((h12) => _toHour24(h12, period) <= max.hour)
        .toList(growable: false);
  }

  List<int> _availableMinutes(DayPeriod period, int hour12) {
    final max = _maxTime;
    final h24 = _toHour24(hour12, period);
    final limit = (max != null && h24 == max.hour) ? max.minute : 59;
    return List<int>.generate(limit + 1, (i) => i, growable: false);
  }

  TimeOfDay get _currentSelection => TimeOfDay(
        hour: _toHour24(_selectedHour12, _selectedPeriod),
        minute: _selectedMinute,
      );

  void _onPeriodChanged(int index) {
    if (_isSyncingWheels) return;
    final periods = _availablePeriods();
    if (index < 0 || index >= periods.length) return;

    HapticFeedback.selectionClick();
    final nextPeriod = periods[index];
    final nextHours = _availableHours(nextPeriod);

    int nextHour12 = _selectedHour12;
    int? targetHourIdx;
    if (!nextHours.contains(nextHour12)) {
      nextHour12 = nextHours.last;
      targetHourIdx = nextHours.length - 1;
    } else {
      final idx = nextHours.indexOf(nextHour12);
      if (_hourController.hasClients && _hourController.selectedItem != idx) {
        targetHourIdx = idx;
      }
    }

    final nextMinutes = _availableMinutes(nextPeriod, nextHour12);
    int nextMinute = _selectedMinute;
    int? targetMinuteIdx;
    if (!nextMinutes.contains(nextMinute)) {
      nextMinute = nextMinutes.last;
      targetMinuteIdx = nextMinutes.length - 1;
    }

    _isSyncingWheels = true;
    if (targetHourIdx != null && _hourController.hasClients) {
      _hourController.jumpToItem(targetHourIdx);
    }
    if (targetMinuteIdx != null && _minuteController.hasClients) {
      _minuteController.jumpToItem(targetMinuteIdx);
    }
    setState(() {
      _selectedPeriod = nextPeriod;
      _selectedHour12 = nextHour12;
      _selectedMinute = nextMinute;
    });
    _isSyncingWheels = false;
  }

  void _onHourChanged(int index) {
    if (_isSyncingWheels) return;
    final hours = _availableHours(_selectedPeriod);
    if (index < 0 || index >= hours.length) return;

    HapticFeedback.selectionClick();
    final nextHour12 = hours[index];
    final nextMinutes = _availableMinutes(_selectedPeriod, nextHour12);

    int nextMinute = _selectedMinute;
    int? targetMinuteIdx;
    if (!nextMinutes.contains(nextMinute)) {
      nextMinute = nextMinutes.last;
      targetMinuteIdx = nextMinutes.length - 1;
    }

    _isSyncingWheels = true;
    if (targetMinuteIdx != null && _minuteController.hasClients) {
      _minuteController.jumpToItem(targetMinuteIdx);
    }
    setState(() {
      _selectedHour12 = nextHour12;
      _selectedMinute = nextMinute;
    });
    _isSyncingWheels = false;
  }

  void _onMinuteChanged(int index) {
    if (_isSyncingWheels) return;
    final minutes = _availableMinutes(_selectedPeriod, _selectedHour12);
    if (index < 0 || index >= minutes.length) return;

    HapticFeedback.selectionClick();
    setState(() {
      _selectedMinute = minutes[index];
    });
  }

  void _confirmSelection() {
    HapticFeedback.selectionClick();
    final liveMax = widget.restrictToCurrentTime ? TimeOfDay.now() : null;
    final result = _clampToMax(_currentSelection, liveMax);
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final periods = _availablePeriods();
    final hours = _availableHours(_selectedPeriod);
    final minutes = _availableMinutes(_selectedPeriod, _selectedHour12);
    final selected = _currentSelection;

    return Dialog(
      backgroundColor: AppColors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(15.r),
          border: Border(
            bottom: BorderSide(color: AppColors.secondary, width: 3.w),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.14),
              blurRadius: 20.r,
              offset: Offset(0, 8.h),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 34.r,
                  height: 34.r,
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(
                    Icons.schedule_rounded,
                    size: 18.sp,
                    color: AppColors.secondary,
                  ),
                ),
                AppSpaces.hSpace10,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select Punch Time',
                        style: AppTextStyles.text14.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textColor,
                        ),
                      ),
                      if (_maxTime != null)
                        Text(
                          'Today: up to ${CorrectionController.formatTime12h(_maxTime!)}',
                          style: AppTextStyles.text10.copyWith(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    Icons.close_rounded,
                    size: 20.sp,
                    color: AppColors.subTextColor,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(minWidth: 32.w, minHeight: 32.h),
                ),
              ],
            ),

            AppSpaces.vSpace12,

            // Selected time preview banner
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  width: 0.8.w,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    CorrectionController.formatTime12h(selected),
                    style: AppTextStyles.text18.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 3.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Text(
                      '24h: ${CorrectionController.formatTime24h(selected)}',
                      style: AppTextStyles.text10.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.secondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            AppSpaces.vSpace12,

            // Column headers
            Row(
              children: [
                Expanded(
                  child: Center(
                    child: Text(
                      'HOUR',
                      style: AppTextStyles.text10.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.subTextColor,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Center(
                    child: Text(
                      'MIN',
                      style: AppTextStyles.text10.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.subTextColor,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Center(
                    child: Text(
                      'AM / PM',
                      style: AppTextStyles.text10.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.subTextColor,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            AppSpaces.vSpace6,

            // 3-column wheel picker
            SizedBox(
              height: 170.h,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Selection highlight band
                  IgnorePointer(
                    child: Container(
                      height: 40.h,
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: AppColors.secondary.withValues(alpha: 0.35),
                          width: 1.w,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      // Hour Wheel
                      Expanded(
                        child: CupertinoPicker.builder(
                          scrollController: _hourController,
                          itemExtent: 40.h,
                          squeeze: 1.1,
                          diameterRatio: 1.3,
                          selectionOverlay: const SizedBox.shrink(),
                          onSelectedItemChanged: _onHourChanged,
                          childCount: hours.length,
                          itemBuilder: (_, idx) {
                            final h = hours[idx];
                            final isSelected = h == _selectedHour12;
                            return Center(
                              child: Text(
                                h.toString().padLeft(2, '0'),
                                style: AppTextStyles.text16.copyWith(
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.subTextColor,
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      Text(
                        ':',
                        style: AppTextStyles.text18.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),

                      // Minute Wheel
                      Expanded(
                        child: CupertinoPicker.builder(
                          scrollController: _minuteController,
                          itemExtent: 40.h,
                          squeeze: 1.1,
                          diameterRatio: 1.3,
                          selectionOverlay: const SizedBox.shrink(),
                          onSelectedItemChanged: _onMinuteChanged,
                          childCount: minutes.length,
                          itemBuilder: (_, idx) {
                            final m = minutes[idx];
                            final isSelected = m == _selectedMinute;
                            return Center(
                              child: Text(
                                m.toString().padLeft(2, '0'),
                                style: AppTextStyles.text16.copyWith(
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.subTextColor,
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      SizedBox(width: 10.w),

                      // AM / PM Wheel
                      Expanded(
                        child: CupertinoPicker.builder(
                          scrollController: _periodController,
                          itemExtent: 40.h,
                          squeeze: 1.1,
                          diameterRatio: 1.3,
                          selectionOverlay: const SizedBox.shrink(),
                          onSelectedItemChanged: _onPeriodChanged,
                          childCount: periods.length,
                          itemBuilder: (_, idx) {
                            final p = periods[idx];
                            final isSelected = p == _selectedPeriod;
                            return Center(
                              child: Text(
                                p == DayPeriod.am ? 'AM' : 'PM',
                                style: AppTextStyles.text14.copyWith(
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? AppColors.secondary
                                      : AppColors.subTextColor,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            AppSpaces.vSpace14,

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: CustomButton(
                    text: 'Cancel',
                    isOutlined: true,
                    borderColor: AppColors.borderColor,
                    textColor: AppColors.textColor,
                    height: 44.h,
                    borderRadius: 10.r,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                AppSpaces.hSpace10,
                Expanded(
                  child: CustomButton(
                    text: 'Set Time',
                    isGradient: true,
                    height: 44.h,
                    borderRadius: 10.r,
                    onPressed: _confirmSelection,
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
