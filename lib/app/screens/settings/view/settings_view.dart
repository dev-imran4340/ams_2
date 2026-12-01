import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_colors.dart';
import '../../../core/utils/app_spaces.dart';
import '../../../core/utils/app_text_styles.dart';
import '../../../core/widgets/custom_card.dart';
import '../../../core/widgets/custom_screen_header.dart';
import '../../../core/widgets/employee_ambient_header.dart';
import '../../../core/widgets/network_boundary_wrapper.dart';
import '../components/settings_card.dart';
import '../controller/settings_controller.dart';

/// Main Settings Screen (replaces the old Profile settings bottom sheet).
class SettingsView extends GetView<SettingsController> {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return NetworkBoundaryWrapper(
      allowOffline: true,
      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,
        body: Stack(
          children: [
            // 1. Curved Ambient Gradient Header
            EmployeeAmbientHeader(height: 220.h),

            // 2. Sticky Header + Scrollable Body
            SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 0),
                    child: const CustomScreenHeader(
                      title: 'Settings',
                      subtitle: 'Preferences, support & app info',
                    ),
                  ),
                  AppSpaces.vSpace14,
                  Expanded(
                    child: Obx(() {
                      if (controller.isLoading.value) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.secondary,
                          ),
                        );
                      }

                      return SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 4.h,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Workplace Preferences
                            CustomCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Workplace Preferences',
                                    style: AppTextStyles.text14.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textColor,
                                    ),
                                  ),
                                  AppSpaces.vSpace12,
                                  Obx(
                                    () => SettingsToggleTile(
                                      icon: Icons.notifications_active_outlined,
                                      iconBgColor: AppColors.liteSecondary
                                          .withValues(alpha: 0.45),
                                      iconColor: AppColors.secondary,
                                      title: 'Notifications',
                                      subtitle:
                                          'Receive push & workplace alerts',
                                      value:
                                          controller.notificationsEnabled.value,
                                      onChanged: controller.toggleNotifications,
                                    ),
                                  ),
                                  const SettingsDivider(),
                                  Obx(
                                    () => SettingsToggleTile(
                                      icon: Icons.location_on_outlined,
                                      iconBgColor: AppColors.litePrimary
                                          .withValues(alpha: 0.35),
                                      iconColor: AppColors.primary,
                                      title: 'Location Access',
                                      subtitle:
                                          'Required for attendance & face/QR punches',
                                      value: controller.locationEnabled.value,
                                      onChanged: controller.toggleLocation,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            AppSpaces.vSpace16,

                            // 2. Notifications
                            SettingsSectionCard(
                              title: 'Notifications',
                              children: [
                                SettingsNavTile(
                                  icon: Icons.tune_rounded,
                                  iconBgColor: AppColors.amberLight,
                                  iconColor: AppColors.amberDark,
                                  title: 'Notification Preferences',
                                  subtitle:
                                      'Manage push & email alert channels',
                                  onTap: controller.openNotificationPreferences,
                                ),
                              ],
                            ),

                            AppSpaces.vSpace16,

                            // 3. Information & Legal
                            SettingsSectionCard(
                              title: 'Information & Legal',
                              children: [
                                SettingsNavTile(
                                  icon: Icons.info_outline_rounded,
                                  iconBgColor: AppColors.litePrimary
                                      .withValues(alpha: 0.35),
                                  iconColor: AppColors.primary,
                                  title: 'About Us',
                                  subtitle:
                                      'Softech Business Services & app info',
                                  onTap: controller.openAboutUs,
                                ),
                                const SettingsDivider(),
                                SettingsNavTile(
                                  icon: Icons.help_outline_rounded,
                                  iconBgColor: AppColors.liteSecondary
                                      .withValues(alpha: 0.45),
                                  iconColor: AppColors.secondary,
                                  title: 'Help & Support',
                                  subtitle: 'FAQs, attendance guide & contact',
                                  onTap: controller.openHelp,
                                ),
                                const SettingsDivider(),
                                SettingsNavTile(
                                  icon: Icons.privacy_tip_outlined,
                                  iconBgColor: AppColors.emeraldLight,
                                  iconColor: AppColors.emeraldDark,
                                  title: 'Privacy & Policy',
                                  subtitle:
                                      'Data protection, location & biometrics',
                                  onTap: controller.openPrivacyPolicy,
                                ),
                                const SettingsDivider(),
                                SettingsNavTile(
                                  icon: Icons.description_outlined,
                                  iconBgColor: AppColors.litePrimary
                                      .withValues(alpha: 0.35),
                                  iconColor: AppColors.primary,
                                  title: 'Terms & Conditions',
                                  subtitle: 'Service terms & usage guidelines',
                                  onTap: controller.openTermsAndConditions,
                                ),
                              ],
                            ),

                            AppSpaces.vSpace20,

                            Center(
                              child: Text(
                                'AMS 2 • Version 2.0.0',
                                style: AppTextStyles.text12.copyWith(
                                  color: AppColors.subTextColor,
                                ),
                              ),
                            ),
                            AppSpaces.vSpace20,
                          ],
                        ),
                      );
                    }),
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
