import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_theme.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/utils/app_colors.dart';
import '../../../../core/utils/app_spaces.dart';
import '../../../../core/utils/app_text_styles.dart';
import '../../../../core/widgets/custom_snackbar.dart';

/// Bottom sheet allowing the user to pick one of the 4 built-in 4-color
/// brand theme presets.
class ThemePickerSheet extends StatelessWidget {
  const ThemePickerSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.transparent,
      builder: (_) => const ThemePickerSheet(),
    );
  }

  Future<void> _applyPreset(
    BuildContext context,
    ThemeController themeController,
    AppColorTheme preset,
  ) async {
    HapticFeedback.selectionClick();
    await themeController.selectPresetTheme(preset);
    if (context.mounted) {
      Navigator.of(context).pop();
      CustomSnackbar.showSuccess(
        title: 'Theme Updated',
        message: '${preset.name} applied successfully.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeController = Get.isRegistered<ThemeController>()
        ? Get.find<ThemeController>()
        : Get.put(ThemeController(), permanent: true);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Padding(
              padding: EdgeInsets.only(top: 10.h, bottom: 6.h),
              child: Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.borderColor,
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
            ),

            // Header
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8.r),
                    decoration: BoxDecoration(
                      color: AppColors.litePrimary.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(
                      Icons.palette_outlined,
                      size: 20.sp,
                      color: AppColors.primary,
                    ),
                  ),
                  AppSpaces.hSpace12,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'App Theme',
                          style: AppTextStyles.text16.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textColor,
                          ),
                        ),
                        Text(
                          'Select your preferred brand color theme',
                          style: AppTextStyles.text12.copyWith(
                            color: AppColors.subTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      color: AppColors.subTextColor,
                      size: 22.sp,
                    ),
                  ),
                ],
              ),
            ),

            AppSpaces.vSpace8,

            // 4 Preset Theme Options
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 18.h),
              child: Obx(() {
                final activeId = themeController.activeColorTheme.value.id;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: AppColorTheme.presets
                      .map(
                        (preset) => _buildPresetTile(
                          theme: preset,
                          isSelected: activeId == preset.id,
                          onTap: () =>
                              _applyPreset(context, themeController, preset),
                        ),
                      )
                      .toList(),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPresetTile({
    required AppColorTheme theme,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15.r),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 14.h),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(15.r),
              border: Border.all(
                color: isSelected ? theme.primary : AppColors.borderColor,
                width: isSelected ? 1.8.w : 1.w,
              ),
            ),
            child: Row(
              children: [
                _buildFourColorDots(
                  primary: theme.primary,
                  litePrimary: theme.litePrimary,
                  secondary: theme.secondary,
                  liteSecondary: theme.liteSecondary,
                ),
                AppSpaces.hSpace12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        theme.name,
                        style: AppTextStyles.text14.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textColor,
                        ),
                      ),
                      AppSpaces.vSpace2,
                      Text(
                        theme.subtitle,
                        style: AppTextStyles.text12.copyWith(
                          color: AppColors.subTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  Icon(
                    Icons.check_circle_rounded,
                    color: theme.primary,
                    size: 22.sp,
                  )
                else
                  Icon(
                    Icons.radio_button_unchecked_rounded,
                    color: AppColors.subTextColor,
                    size: 20.sp,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFourColorDots({
    required Color primary,
    required Color litePrimary,
    required Color secondary,
    required Color liteSecondary,
  }) {
    final colors = [primary, litePrimary, secondary, liteSecondary];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: colors.map((c) {
        return Container(
          width: 18.r,
          height: 18.r,
          margin: EdgeInsets.only(right: 4.w),
          decoration: BoxDecoration(
            color: c,
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.borderColor,
              width: 1.w,
            ),
          ),
        );
      }).toList(),
    );
  }
}
