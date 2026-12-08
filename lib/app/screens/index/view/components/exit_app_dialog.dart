import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../../core/utils/app_colors.dart';
import '../../../../core/utils/app_spaces.dart';
import '../../../../core/utils/app_text_styles.dart';
import '../../../../core/widgets/custom_button.dart';

/// Modern, theme-aware confirmation dialog shown when the user presses the
/// system back button on the root tab to exit AMS 2.
class ExitAppDialog extends StatelessWidget {
  const ExitAppDialog({super.key});

  static Future<bool> show() async {
    if (Get.isDialogOpen == true) return false;
    final result = await Get.dialog<bool>(
      const ExitAppDialog(),
      barrierDismissible: true,
    );
    return result == true;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(18.r),
          border: Border(
            bottom: BorderSide(color: AppColors.secondary, width: 3.w),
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
                    colors: [AppColors.primary, AppColors.secondary],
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
                      width: 68.r,
                      height: 68.r,
                      decoration: BoxDecoration(
                        color: AppColors.litePrimary.withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: 50.r,
                        height: 50.r,
                        decoration: BoxDecoration(
                          color: AppColors.litePrimary.withValues(alpha: 0.45),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.exit_to_app_rounded,
                          color: AppColors.primary,
                          size: 26.sp,
                        ),
                      ),
                    ),

                    AppSpaces.vSpace14,

                    Text(
                      'Exit App?',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.text18.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textColor,
                      ),
                    ),

                    AppSpaces.vSpace8,

                    Text(
                      'Are you sure you want to close AMS 2?',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.text14.copyWith(
                        color: AppColors.subTextColor,
                        height: 1.4,
                      ),
                    ),

                    AppSpaces.vSpace20,

                    Row(
                      children: [
                        Expanded(
                          child: CustomButton(
                            text: 'Stay',
                            isOutlined: true,
                            borderColor: AppColors.borderColor,
                            textColor: AppColors.textColor,
                            backgroundColor: AppColors.cardBackground,
                            onPressed: () => Get.back(result: false),
                          ),
                        ),
                        AppSpaces.hSpace10,
                        Expanded(
                          child: CustomButton(
                            text: 'Exit',
                            isGradient: true,
                            onPressed: () => Get.back(result: true),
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
    );
  }
}
