import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../utils/app_colors.dart';
import '../utils/app_spaces.dart';
import '../utils/app_text_styles.dart';
import 'custom_button.dart';
import 'custom_snackbar.dart';

/// Centralized dialog for displaying specific backend business/validation messages.
class CustomErrorDialog {
  static String? _lastKey;
  static DateTime? _lastShownAt;
  static const Duration _dedupeWindow = Duration(seconds: 3);

  static void show({
    required String title,
    required String message,
    IconData icon = Icons.info_outline_rounded,
  }) {
    final key = '$title|$message';
    final now = DateTime.now();
    if (_lastKey == key &&
        _lastShownAt != null &&
        now.difference(_lastShownAt!) < _dedupeWindow) {
      return;
    }
    _lastKey = key;
    _lastShownAt = now;

    if (Get.overlayContext == null && Get.context == null) {
      CustomSnackbar.showError(title: title, message: message);
      return;
    }

    if (Get.isDialogOpen == true) {
      return;
    }

    try {
      Get.dialog(
        Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(15.r),
              border: Border(
                bottom: BorderSide(color: AppColors.secondary, width: 3.w),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.2),
                  blurRadius: 16.r,
                  offset: Offset(0, 6.h),
                ),
              ],
            ),
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 14.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48.r,
                  height: 48.r,
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    color: AppColors.error,
                    size: 26.sp,
                  ),
                ),
                AppSpaces.vSpace12,
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.text16.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textColor,
                  ),
                ),
                AppSpaces.vSpace8,
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.text14.copyWith(
                    color: AppColors.subTextColor,
                    height: 1.4,
                  ),
                ),
                AppSpaces.vSpace16,
                CustomButton(
                  text: 'OK',
                  isGradient: true,
                  width: double.infinity,
                  height: 42.h,
                  onPressed: () {
                    if (Get.isDialogOpen == true) {
                      Get.back();
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        barrierDismissible: true,
      );
    } catch (_) {
      CustomSnackbar.showError(title: title, message: message);
    }
  }
}
