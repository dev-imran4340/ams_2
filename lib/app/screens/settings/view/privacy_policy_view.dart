import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_colors.dart';
import '../../../core/utils/app_spaces.dart';
import '../../../core/utils/app_text_styles.dart';
import '../../../core/widgets/custom_screen_header.dart';
import '../../../core/widgets/employee_ambient_header.dart';
import '../../../core/widgets/network_boundary_wrapper.dart';
import '../components/settings_card.dart';
import '../controller/settings_controller.dart';

/// Privacy & Policy screen explaining AMS 2 data, location, and biometric handling.
class PrivacyPolicyView extends GetView<SettingsController> {
  const PrivacyPolicyView({super.key});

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
                      title: 'Privacy & Policy',
                      subtitle: 'How we protect your data',
                    ),
                  ),
                  AppSpaces.vSpace14,
                  Expanded(
                    child: SingleChildScrollView(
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
                          SettingsSectionCard(
                            title: '1. Information We Collect',
                            children: [
                              Text(
                                'AMS 2 collects only the workplace information required by your organization to manage attendance, leave, shifts, and payroll—such as your employee profile, check-in/check-out timestamps, device identifier, and authorized verification records.',
                                style: AppTextStyles.text12.copyWith(
                                  color: AppColors.subTextColor,
                                  height: 1.55,
                                ),
                              ),
                            ],
                          ),

                          AppSpaces.vSpace14,

                          SettingsSectionCard(
                            title: '2. Location & Geofencing',
                            children: [
                              Text(
                                'Location access is used strictly during attendance check-in, check-out, or break actions to verify that you are within your organization’s authorized workplace geofence. Your location is not tracked continuously in the background.',
                                style: AppTextStyles.text12.copyWith(
                                  color: AppColors.subTextColor,
                                  height: 1.55,
                                ),
                              ),
                            ],
                          ),

                          AppSpaces.vSpace14,

                          SettingsSectionCard(
                            title: '3. Camera & Face Verification',
                            children: [
                              Text(
                                'Camera access is used solely for scanning workplace QR codes and performing face verification against your enrolled reference photo. Facial embeddings are processed securely for identity verification and are never shared with third parties.',
                                style: AppTextStyles.text12.copyWith(
                                  color: AppColors.subTextColor,
                                  height: 1.55,
                                ),
                              ),
                            ],
                          ),

                          AppSpaces.vSpace14,

                          SettingsSectionCard(
                            title: '4. Data Security & Retention',
                            children: [
                              Text(
                                'All API communication is encrypted over HTTPS with device-bound authentication tokens. Access to records is strictly controlled by your organization’s server-side permissions.',
                                style: AppTextStyles.text12.copyWith(
                                  color: AppColors.subTextColor,
                                  height: 1.55,
                                ),
                              ),
                            ],
                          ),

                          AppSpaces.vSpace14,

                          SettingsSectionCard(
                            title: '5. Contact Privacy Team',
                            children: [
                              SettingsNavTile(
                                icon: Icons.email_outlined,
                                iconBgColor: AppColors.litePrimary
                                    .withValues(alpha: 0.35),
                                iconColor: AppColors.primary,
                                title: 'Privacy Inquiries',
                                subtitle:
                                    'reception@softechbusinessservices.com',
                                onTap: () => controller.launchEmail(
                                  'reception@softechbusinessservices.com',
                                  subject: 'AMS 2 Privacy Policy Inquiry',
                                ),
                              ),
                            ],
                          ),

                          AppSpaces.vSpace20,
                        ],
                      ),
                    ),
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
