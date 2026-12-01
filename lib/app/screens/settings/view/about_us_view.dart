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

/// About Us screen displaying Softech Business Services company profile & contact actions.
class AboutUsView extends GetView<SettingsController> {
  const AboutUsView({super.key});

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
                      title: 'About Us',
                      subtitle: 'Softech Business Services',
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
                          // Company Logo & Overview Card
                          CustomCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 6.h),
                                    child: Image.asset(
                                      'assets/images/softech.png',
                                      height: 84.h,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, _, _) => Icon(
                                        Icons.business_rounded,
                                        size: 56.sp,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ),
                                AppSpaces.vSpace12,
                                Row(
                                  children: [
                                    Container(
                                      width: 32.r,
                                      height: 32.r,
                                      decoration: BoxDecoration(
                                        color: AppColors.liteSecondary
                                            .withValues(alpha: 0.45),
                                        borderRadius: BorderRadius.circular(8.r),
                                      ),
                                      child: Icon(
                                        Icons.verified_user_outlined,
                                        size: 18.sp,
                                        color: AppColors.secondary,
                                      ),
                                    ),
                                    AppSpaces.hSpace10,
                                    Expanded(
                                      child: Text(
                                        'AMS & Payroll Suite',
                                        style: AppTextStyles.text16.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                AppSpaces.vSpace10,
                                Text(
                                  'This is a professional, authentic, and secure Smart Attendance Management App developed for businesses to manage employee attendance, shifts, leave, payroll, and workplace operations. Employees verify presence via face recognition, QR code, and authorized geofence locations.',
                                  style: AppTextStyles.text12.copyWith(
                                    color: AppColors.subTextColor,
                                    height: 1.55,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          AppSpaces.vSpace16,

                          // Contact & Location Details (matching smart_attendance AboutTab)
                          SettingsSectionCard(
                            title: 'Contact Information',
                            children: [
                              SettingsNavTile(
                                icon: Icons.phone_outlined,
                                iconBgColor: AppColors.liteSecondary
                                    .withValues(alpha: 0.45),
                                iconColor: AppColors.secondary,
                                title: 'Phone',
                                subtitle: '(051) 2308311',
                                onTap: () =>
                                    controller.makePhoneCall('0512308311'),
                              ),
                              const SettingsDivider(),
                              SettingsNavTile(
                                icon: Icons.email_outlined,
                                iconBgColor: AppColors.litePrimary
                                    .withValues(alpha: 0.35),
                                iconColor: AppColors.primary,
                                title: 'Email',
                                subtitle:
                                    'reception@softechbusinessservices.com',
                                onTap: () => controller.launchEmail(
                                  'reception@softechbusinessservices.com',
                                ),
                              ),
                              const SettingsDivider(),
                              SettingsNavTile(
                                icon: Icons.language_outlined,
                                iconBgColor: AppColors.purpleLight,
                                iconColor: AppColors.purpleDeep,
                                title: 'Website',
                                subtitle: 'www.softechbusinessservices.com',
                                onTap: () => controller.launchWebsite(
                                  'https://softechbusinessservices.com/',
                                ),
                              ),
                              const SettingsDivider(),
                              SettingsNavTile(
                                icon: Icons.location_on_outlined,
                                iconBgColor: AppColors.amberLight,
                                iconColor: AppColors.amberDark,
                                title: 'Office Address',
                                subtitle:
                                    '15th Floor, New, State Life Tower, Jinnah Ave, Block L F 7/4 Blue Area, Islamabad, Islamabad Capital Territory 44010',
                                onTap: () => controller.launchMap(
                                  'Softech Business Services. Floor 15, State Life Tower, F-7/4, Jinnah Avenue, Blue Area Islamabad, Pakistan',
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
