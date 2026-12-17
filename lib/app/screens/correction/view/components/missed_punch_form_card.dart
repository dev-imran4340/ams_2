import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../../core/utils/app_colors.dart';
import '../../../../core/utils/app_spaces.dart';
import '../../../../core/utils/app_text_styles.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../controller/correction_controller.dart';

/// Modern, to-the-point Attendance Correction Form
/// Designed for maximum ease of use with instant date/time selection,
/// punch type selector, quick-reason chips, and clean validation.
class MissedPunchFormCard extends GetView<CorrectionController> {
  const MissedPunchFormCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Form(
      key: controller.formKey,
      child: CustomCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── 0. TARGET CORRECTION DATE HEADER (TODAY OR SELECTED CARD DATE) ───
            _buildDateBanner(),

            AppSpaces.vSpace14,

            // ─── 1. PUNCH KIND EXPANDABLE SELECTOR ───
            _buildSectionLabel(
              icon: Icons.touch_app_rounded,
              title: 'WHAT (PUNCH TYPE)',
            ),
            AppSpaces.vSpace8,
            _buildExpandablePunchKindTile(),

            AppSpaces.vSpace14,

            // ─── 2. TIME SELECTOR ───
            _buildSectionLabel(
              icon: Icons.schedule_rounded,
              title: 'TIME',
            ),
            AppSpaces.vSpace8,
            _buildTimeTile(context),

            AppSpaces.vSpace14,

            // ─── 3. REASON & JUSTIFICATION ───
            _buildReasonHeader(),
            AppSpaces.vSpace8,
            _buildQuickReasonChips(),
            AppSpaces.vSpace10,
            _buildReasonInput(),

            AppSpaces.vSpace14,

            // ─── 4. NEXT MORNING / OVERNIGHT SWITCH ───
            _buildOvernightToggle(),

            AppSpaces.vSpace12,

            // ─── 5. MULTI-PUNCH STAGING (+ ADD ANOTHER PUNCH) ───
            _buildMultiPunchSection(),

            AppSpaces.vSpace20,

            // ─── 6. SUBMIT REQUEST BUTTON ───
            Obx(
              () => CustomButton(
                text: 'Submit Request',
                isLoading: controller.isSubmitting.value,
                isGradient: true,
                onPressed: controller.isSubmitting.value
                    ? null
                    : () => controller.submitForm(context),
                icon: Icon(
                  Icons.send_rounded,
                  size: 15.sp,
                  color: AppColors.white,
                ),
                height: 48.h,
                borderRadius: 12.r,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Minimal modern section label with icon
  Widget _buildSectionLabel({required IconData icon, required String title}) {
    return Row(
      children: [
        Icon(
          icon,
          size: 12.sp,
          color: AppColors.secondary,
        ),
        AppSpaces.hSpace6,
        Text(
          title,
          style: AppTextStyles.text10.copyWith(
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
            color: AppColors.subTextColor,
          ),
        ),
      ],
    );
  }

  /// Read-only target date banner (Today when opened directly, or selected card date)
  Widget _buildDateBanner() {
    return Obx(() {
      final dt = controller.selectedDate.value ?? DateTime.now();
      final now = DateTime.now();
      final isToday =
          dt.year == now.year && dt.month == now.month && dt.day == now.day;
      final fullDate = CorrectionController.formatDate(dt);
      final relativeLabel = CorrectionController.formatRelativeDate(dt);
      final titleText =
          relativeLabel == fullDate ? fullDate : '$relativeLabel • $fullDate';

      return Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.16),
            width: 0.8.w,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 28.r,
              height: 28.r,
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(6.r),
              ),
              child: Icon(
                isToday ? Icons.today_rounded : Icons.event_available_rounded,
                size: 14.sp,
                color: AppColors.secondary,
              ),
            ),
            AppSpaces.hSpace8,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleText,
                    style: AppTextStyles.text12.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textColor,
                    ),
                  ),
                  Text(
                    isToday
                        ? 'Correction applies to today only'
                        : 'Correction applies to selected attendance date',
                    style: AppTextStyles.text10.copyWith(
                      color: AppColors.subTextColor,
                      fontSize: 9.sp,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6.r),
              ),
              child: Text(
                isToday ? 'TODAY' : 'SELECTED',
                style: AppTextStyles.text10.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 9.sp,
                  color: AppColors.secondary,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  /// Expandable tile for selecting one of the 4 punch types (auto-collapses on select)
  Widget _buildExpandablePunchKindTile() {
    final kinds = [
      {'key': 'in', 'label': 'Check-In', 'icon': Icons.login_rounded},
      {'key': 'out', 'label': 'Check-Out', 'icon': Icons.logout_rounded},
      {'key': 'break_start', 'label': 'Break In', 'icon': Icons.coffee_rounded},
      {'key': 'break_end', 'label': 'Break Out', 'icon': Icons.work_outline_rounded},
    ];

    return Obx(() {
      final currentKind = controller.selectedKind.value;
      final isExpanded = controller.isPunchTypeExpanded.value;
      final selectedItem = kinds.firstWhere(
        (k) => k['key'] == currentKind,
        orElse: () => kinds.first,
      );

      return Container(
        decoration: BoxDecoration(
          color: AppColors.inputFill,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: isExpanded ? AppColors.secondary : AppColors.borderColor,
            width: 1.w,
          ),
        ),
        child: Column(
          children: [
            InkWell(
              onTap: controller.togglePunchTypeExpanded,
              borderRadius: BorderRadius.circular(10.r),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 11.h),
                child: Row(
                  children: [
                    Icon(
                      selectedItem['icon'] as IconData,
                      size: 16.sp,
                      color: AppColors.secondary,
                    ),
                    AppSpaces.hSpace10,
                    Expanded(
                      child: Text(
                        selectedItem['label'] as String,
                        style: AppTextStyles.text12.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textColor,
                        ),
                      ),
                    ),
                    Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 20.sp,
                      color: AppColors.subTextColor,
                    ),
                  ],
                ),
              ),
            ),
            if (isExpanded) ...[
              Divider(
                height: 1.h,
                thickness: 0.8.h,
                color: AppColors.borderColor,
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 6.h),
                child: Column(
                  children: kinds.map((item) {
                    final key = item['key'] as String;
                    final label = item['label'] as String;
                    final icon = item['icon'] as IconData;
                    final isSelected = currentKind == key;

                    return InkWell(
                      onTap: () => controller.selectPunchKind(key),
                      borderRadius: BorderRadius.circular(8.r),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 9.h,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary.withValues(alpha: 0.1)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              icon,
                              size: 15.sp,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.subTextColor,
                            ),
                            AppSpaces.hSpace10,
                            Expanded(
                              child: Text(
                                label,
                                style: AppTextStyles.text12.copyWith(
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textColor,
                                ),
                              ),
                            ),
                            if (isSelected)
                              Icon(
                                Icons.check_circle_rounded,
                                size: 15.sp,
                                color: AppColors.secondary,
                              ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }

  /// Full-width Time picker tile
  Widget _buildTimeTile(BuildContext context) {
    return Obx(() {
      final t = controller.selectedTime.value;
      final time12 = CorrectionController.formatTime12h(t);
      final time24 = CorrectionController.formatTime24h(t);

      return InkWell(
        onTap: () => controller.pickTime(context),
        borderRadius: BorderRadius.circular(10.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: AppColors.inputFill,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(
              color: AppColors.borderColor,
              width: 1.w,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 30.r,
                height: 30.r,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Icon(
                  Icons.schedule_rounded,
                  size: 15.sp,
                  color: AppColors.primary,
                ),
              ),
              AppSpaces.hSpace10,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      time12,
                      style: AppTextStyles.text12.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textColor,
                      ),
                    ),
                    Text(
                      '24h: $time24',
                      style: AppTextStyles.text10.copyWith(
                        color: AppColors.subTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.edit_outlined,
                size: 15.sp,
                color: AppColors.subTextColor,
              ),
            ],
          ),
        ),
      );
    });
  }

  /// Clean, compact Overnight toggle row
  Widget _buildOvernightToggle() {
    return Obx(() {
      final isNext = controller.isNextDay.value;

      return InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          controller.isNextDay.value = !isNext;
        },
        borderRadius: BorderRadius.circular(10.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
          decoration: BoxDecoration(
            color: isNext
                ? AppColors.secondary.withValues(alpha: 0.08)
                : AppColors.inputFill.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(
              color: isNext
                  ? AppColors.secondary.withValues(alpha: 0.4)
                  : AppColors.borderColor,
              width: 0.8.w,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.nightlight_outlined,
                size: 14.sp,
                color: isNext ? AppColors.secondary : AppColors.subTextColor,
              ),
              AppSpaces.hSpace8,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Overnight Shift Punch',
                      style: AppTextStyles.text10.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textColor,
                      ),
                    ),
                    Text(
                      'Check if punch falls on next morning',
                      style: AppTextStyles.text10.copyWith(
                        color: AppColors.subTextColor,
                        fontSize: 9.sp,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: isNext,
                activeThumbColor: AppColors.white,
                activeTrackColor: AppColors.secondary,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: (val) {
                  controller.isNextDay.value = val;
                },
              ),
            ],
          ),
        ),
      );
    });
  }

  /// Allows staging multiple punches (up to 10) for the selected date per doc/api.md
  Widget _buildMultiPunchSection() {
    return Obx(() {
      final staged = controller.punchesToAdd;
      final canAddMore =
          staged.length < CorrectionController.maxPunchesPerRequest;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                staged.isEmpty
                    ? 'Need multiple punches for this day?'
                    : 'Punches to Add (${staged.length}/${CorrectionController.maxPunchesPerRequest})',
                style: AppTextStyles.text10.copyWith(
                  color: AppColors.subTextColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              InkWell(
                onTap: canAddMore ? controller.addCurrentPunchToList : null,
                borderRadius: BorderRadius.circular(8.r),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: canAddMore
                        ? AppColors.secondary.withValues(alpha: 0.12)
                        : AppColors.borderColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(
                      color: canAddMore
                          ? AppColors.secondary.withValues(alpha: 0.5)
                          : AppColors.borderColor,
                      width: 0.8.w,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add_circle_outline_rounded,
                        size: 13.sp,
                        color: canAddMore
                            ? AppColors.secondary
                            : AppColors.subTextColor,
                      ),
                      AppSpaces.hSpace4,
                      Text(
                        'Add Punch',
                        style: AppTextStyles.text10.copyWith(
                          fontWeight: FontWeight.bold,
                          color: canAddMore
                              ? AppColors.secondary
                              : AppColors.subTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (staged.isNotEmpty) ...[
            AppSpaces.vSpace8,
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: List.generate(staged.length, (index) {
                final item = staged[index];
                final label =
                    CorrectionController.formatPunchKindLabel(item.kind);
                return Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      width: 0.8.w,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$label • ${item.time}${item.nextDay ? ' (+1d)' : ''}',
                        style: AppTextStyles.text10.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textColor,
                        ),
                      ),
                      AppSpaces.hSpace6,
                      InkWell(
                        onTap: () => controller.removePunchAt(index),
                        child: Icon(
                          Icons.close_rounded,
                          size: 13.sp,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ],
        ],
      );
    });
  }

  /// Reason section header with live counter badge
  Widget _buildReasonHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildSectionLabel(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'REASON FOR ADJUSTMENT',
        ),
        Obx(() {
          final count = controller.reasonCharCount.value;
          final isOver = count > 500;
          return Container(
            padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
            decoration: BoxDecoration(
              color: isOver
                  ? AppColors.error.withValues(alpha: 0.12)
                  : AppColors.borderColor.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(6.r),
            ),
            child: Text(
              '$count / 500',
              style: AppTextStyles.text10.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 9.sp,
                color: isOver ? AppColors.error : AppColors.subTextColor,
              ),
            ),
          );
        }),
      ],
    );
  }

  /// Quick-select preset reason chips (single-line horizontal scroll)
  Widget _buildQuickReasonChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: controller.quickReasons.map((reason) {
          return Padding(
            padding: EdgeInsets.only(right: 6.w),
            child: InkWell(
              onTap: () => controller.setQuickReason(reason),
              borderRadius: BorderRadius.circular(8.r),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(
                    color: AppColors.borderColor,
                    width: 0.8.w,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_rounded,
                      size: 11.sp,
                      color: AppColors.secondary,
                    ),
                    AppSpaces.hSpace4,
                    Text(
                      reason,
                      style: AppTextStyles.text10.copyWith(
                        color: AppColors.textColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Clean, focused multi-line text input
  Widget _buildReasonInput() {
    return CustomTextField(
      controller: controller.remarksController,
      focusNode: controller.remarksFocusNode,
      maxLines: 3,
      maxLength: 500,
      hintText: 'Briefly explain why this punch was missed or adjusted...',
      fillColor: AppColors.inputFill,
      borderColor: AppColors.borderColor,
      borderRadius: 10.r,
      contentPadding: EdgeInsets.symmetric(
        horizontal: 12.w,
        vertical: 10.h,
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Reason is required for correction approval.';
        }
        if (value.trim().length < 5) {
          return 'Please provide at least 5 characters.';
        }
        if (value.trim().length > 500) {
          return 'Reason cannot exceed 500 characters.';
        }
        return null;
      },
    );
  }
}
