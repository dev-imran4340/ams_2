import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/utils/app_colors.dart';
import '../../../../core/utils/app_spaces.dart';
import '../../../../core/utils/app_text_styles.dart';
import '../../model/leave_model.dart';

class LeaveBalanceDetailsSheet extends StatelessWidget {
  final LeaveBalanceModel item;

  const LeaveBalanceDetailsSheet({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final accent = item.accentColor;
    final rows = _detailRows(item);
    final yearLabel = _yearLabel(item);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24.r),
          topRight: Radius.circular(24.r),
        ),
        border: Border.all(
          color: AppColors.borderColor,
          width: 1.w,
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppSpaces.vSpace10,
            Container(
              width: 42.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: AppColors.borderColor,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            AppSpaces.vSpace12,
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Row(
                children: [
                  Container(
                    width: 36.r,
                    height: 36.r,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.event_available_rounded, size: 18.sp, color: accent),
                  ),
                  AppSpaces.hSpace12,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.leaveType,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.text18.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textColor,
                          ),
                        ),
                        if (yearLabel.isNotEmpty) ...[
                          AppSpaces.vSpace2,
                          Text(
                            yearLabel,
                            style: AppTextStyles.text10.copyWith(
                              color: AppColors.subTextColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(20.r),
                    child: Container(
                      padding: EdgeInsets.all(6.r),
                      decoration: BoxDecoration(
                        color: AppColors.inputFill,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.borderColor,
                          width: 1.w,
                        ),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16.sp,
                        color: AppColors.subTextColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            AppSpaces.vSpace12,
            Divider(height: 1.h, thickness: 1.h, color: AppColors.borderColor),
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 20.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _heroTile(
                            label: 'Bookable',
                            value: item.amountLabel('bookable', item.bookable),
                            accent: accent,
                          ),
                        ),
                        AppSpaces.hSpace12,
                        Expanded(
                          child: _heroTile(
                            label: 'Available',
                            value: item.amountLabel('available', item.available),
                            accent: accent,
                          ),
                        ),
                      ],
                    ),
                    AppSpaces.vSpace14,
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground,
                        borderRadius: BorderRadius.circular(15.r),
                        border: Border.all(color: AppColors.borderColor, width: 1.w),
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < rows.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1.h,
                                thickness: 1.h,
                                color: AppColors.borderColor,
                              ),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      rows[i].$1,
                                      style: AppTextStyles.text12.copyWith(
                                        color: AppColors.subTextColor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    rows[i].$2,
                                    style: AppTextStyles.text12.copyWith(
                                      color: AppColors.textColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (item.hasWorkingCalculation) ...[
                      AppSpaces.vSpace14,
                      Text(
                        'How this total was worked out',
                        style: AppTextStyles.text12.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textColor,
                        ),
                      ),
                      AppSpaces.vSpace8,
                      ...item.workingCalculationText!
                          .split('\n')
                          .map((line) => line.trim())
                          .where((line) => line.isNotEmpty)
                          .map(
                            (line) => Padding(
                              padding: EdgeInsets.only(bottom: 4.h),
                              child: Text(
                                line,
                                style: AppTextStyles.text12.copyWith(
                                  color: AppColors.subTextColor,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroTile({
    required String label,
    required String value,
    required Color accent,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(15.r),
        border: Border(
          bottom: BorderSide(color: accent, width: 3.w),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.text10.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.subTextColor,
            ),
          ),
          AppSpaces.vSpace4,
          Text(
            value,
            style: AppTextStyles.text16.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.textColor,
            ),
          ),
        ],
      ),
    );
  }
}

List<(String, String)> _detailRows(LeaveBalanceModel item) {
  final candidates = <(String, String, double, bool)>[
    ('Entitlement', item.amountLabel('entitlement', item.entitlement), item.entitlement, false),
    ('Earned', item.amountLabel('earned', item.earned), item.earned, true),
    ('Adjusted', item.amountLabel('adjusted', item.adjusted), item.adjusted, false),
    ('Carried', item.amountLabel('carried', item.carried), item.carried, false),
    ('Carried left', item.amountLabel('carried_left', item.carriedLeft), item.carriedLeft, false),
    ('Expired', item.amountLabel('expired', item.expired), item.expired, false),
    ('Taken', item.amountLabel('taken', item.taken), item.taken, true),
    ('Booked', item.amountLabel('booked', item.booked), item.booked, false),
    ('Pending', item.amountLabel('pending', item.pending), item.pending, true),
    ('Holidays', item.amountLabel('holidays', item.holidays), item.holidays, false),
    ('Unpaid', item.amountLabel('unpaid', item.unpaid), item.unpaid, false),
    ('Total', item.amountLabel('total', item.total), item.total, false),
  ];

  return [
    for (final row in candidates)
      if (row.$4 || row.$3 != 0) (row.$1, row.$2),
  ];
}

String _yearLabel(LeaveBalanceModel item) {
  if (item.yearStartsOn.isEmpty || item.yearEndsOn.isEmpty) return '';
  return '${_formatIso(item.yearStartsOn)} – ${_formatIso(item.yearEndsOn)}';
}

String _formatIso(String iso) {
  final dt = DateTime.tryParse(iso);
  if (dt == null) return iso;
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
}
