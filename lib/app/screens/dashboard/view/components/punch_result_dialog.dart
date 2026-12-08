import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../../core/utils/app_colors.dart';
import '../../../../core/utils/app_spaces.dart';
import '../../../../core/utils/app_text_styles.dart';
import '../../../../core/widgets/custom_button.dart';

/// Displays API punch outcomes (success, location/rule conflicts, mock GPS,
/// network or server errors) in a clean, user-friendly dialog styled strictly
/// with the active 4-color theme.
class PunchResultDialog extends StatelessWidget {
  final bool isSuccess;
  final String title;
  final String message;
  final bool isConflict;
  final bool isNetworkError;
  final Future<String?>? currentLocationFuture;
  final Future<String?>? assignedOfficeFuture;

  const PunchResultDialog({
    super.key,
    required this.isSuccess,
    required this.title,
    required this.message,
    this.isConflict = false,
    this.isNetworkError = false,
    this.currentLocationFuture,
    this.assignedOfficeFuture,
  });

  static Future<void> show({
    required bool isSuccess,
    required String title,
    required String message,
    bool isConflict = false,
    bool isNetworkError = false,
    Future<String?>? currentLocationFuture,
    Future<String?>? assignedOfficeFuture,
  }) async {
    if (Get.isDialogOpen == true) {
      Get.back();
    }
    await Get.dialog(
      PunchResultDialog(
        isSuccess: isSuccess,
        title: title,
        message: message,
        isConflict: isConflict,
        isNetworkError: isNetworkError,
        currentLocationFuture: currentLocationFuture,
        assignedOfficeFuture: assignedOfficeFuture,
      ),
      barrierDismissible: true,
    );
  }

  Color get _accentColor {
    if (isSuccess || isConflict) return AppColors.secondary;
    return AppColors.error;
  }

  Color get _iconBackground {
    if (isSuccess) return AppColors.liteSecondary.withValues(alpha: 0.35);
    if (isConflict) return AppColors.litePrimary.withValues(alpha: 0.30);
    return AppColors.roseLight;
  }

  Color get _iconColor {
    if (isSuccess || isConflict) return AppColors.primary;
    return AppColors.roseDark;
  }

  IconData get _icon {
    if (isSuccess) return Icons.check_circle_rounded;
    if (isNetworkError) return Icons.wifi_off_rounded;
    if (isConflict) {
      final lower = message.toLowerCase();
      if (lower.contains('location') ||
          lower.contains('mock') ||
          lower.contains('zone')) {
        return Icons.location_off_rounded;
      }
      return Icons.info_outline_rounded;
    }
    return Icons.error_outline_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accentColor;
    final showLocationBox = !isSuccess &&
        isConflict &&
        (currentLocationFuture != null || assignedOfficeFuture != null);

    return Dialog(
      backgroundColor: AppColors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(18.r),
          border: Border(
            bottom: BorderSide(color: accent, width: 3.w),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.16),
              blurRadius: 24.r,
              offset: Offset(0, 10.h),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Active Theme Top Gradient Bar
              Container(
                height: 5.h,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: (isSuccess || isConflict)
                        ? [AppColors.primary, AppColors.secondary]
                        : [AppColors.error, AppColors.primary],
                  ),
                ),
              ),

              Padding(
                padding: EdgeInsets.fromLTRB(18.w, 22.h, 18.w, 18.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Layered Theme Icon Halo
                    Container(
                      width: 72.r,
                      height: 72.r,
                      decoration: BoxDecoration(
                        color: _iconBackground.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: 54.r,
                        height: 54.r,
                        decoration: BoxDecoration(
                          color: _iconBackground,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _icon,
                          color: _iconColor,
                          size: 28.sp,
                        ),
                      ),
                    ),

                    AppSpaces.vSpace14,

                    // Clean Title
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.text18.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textColor,
                      ),
                    ),

                    AppSpaces.vSpace10,

                    // User-friendly Message Container
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 12.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.inputFill,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: AppColors.borderColor.withValues(alpha: 0.7),
                          width: 0.8.w,
                        ),
                      ),
                      child: Text(
                        message,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.text14.copyWith(
                          color: AppColors.textColor,
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),

                    if (showLocationBox) ...[
                      AppSpaces.vSpace12,
                      _buildLocationDetailsBox(),
                    ],

                    AppSpaces.vSpace18,

                    // Primary Action Button using Active Theme Gradient
                    CustomButton(
                      text: 'OK',
                      isGradient: true,
                      onPressed: () {
                        if (Get.isDialogOpen == true) {
                          Get.back();
                        } else {
                          Navigator.of(context).pop();
                        }
                      },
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

  Widget _buildLocationDetailsBox() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: AppColors.litePrimary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: AppColors.secondary.withValues(alpha: 0.35),
          width: 1.w,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (currentLocationFuture != null)
            FutureBuilder<String?>(
              future: currentLocationFuture,
              builder: (context, snapshot) {
                final isWaiting =
                    snapshot.connectionState == ConnectionState.waiting;
                final locationName = snapshot.data?.trim();
                if (!isWaiting &&
                    (locationName == null || locationName.isEmpty)) {
                  return const SizedBox.shrink();
                }
                return _buildLocationRow(
                  icon: Icons.location_on_outlined,
                  iconColor: AppColors.secondary,
                  label: 'Your Current Location',
                  value: isWaiting ? 'Detecting location name...' : locationName!,
                );
              },
            ),
          if (assignedOfficeFuture != null)
            FutureBuilder<String?>(
              future: assignedOfficeFuture,
              builder: (context, snapshot) {
                final isWaiting =
                    snapshot.connectionState == ConnectionState.waiting;
                final officeName = snapshot.data?.trim();
                if (!isWaiting &&
                    (officeName == null || officeName.isEmpty)) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: EdgeInsets.only(
                    top: currentLocationFuture != null ? 8.h : 0,
                  ),
                  child: _buildLocationRow(
                    icon: Icons.business_outlined,
                    iconColor: AppColors.primary,
                    label: 'Assigned Office',
                    value: isWaiting ? 'Loading office...' : officeName!,
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildLocationRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 2.h),
          child: Icon(icon, size: 16.sp, color: iconColor),
        ),
        AppSpaces.hSpace8,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.text10.copyWith(
                  color: AppColors.subTextColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                value,
                style: AppTextStyles.text12.copyWith(
                  color: AppColors.textColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
