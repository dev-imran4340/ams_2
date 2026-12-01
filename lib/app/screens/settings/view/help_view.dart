import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_colors.dart';
import '../../../core/utils/app_spaces.dart';
import '../../../core/utils/app_text_styles.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_card.dart';
import '../../../core/widgets/custom_screen_header.dart';
import '../../../core/widgets/employee_ambient_header.dart';
import '../../../core/widgets/network_boundary_wrapper.dart';
import '../components/settings_card.dart';
import '../controller/settings_controller.dart';

/// Help & Support screen with FAQs and quick support actions.
class HelpView extends GetView<SettingsController> {
  const HelpView({super.key});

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
                      title: 'Help & Support',
                      subtitle: 'FAQs & assistance',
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
                          // Quick Assistance Card
                          CustomCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Need Assistance?',
                                  style: AppTextStyles.text14.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textColor,
                                  ),
                                ),
                                AppSpaces.vSpace6,
                                Text(
                                  'If you are facing issues with check-in, face verification, leave requests, or payslips, you can raise a support ticket or reach our support desk directly.',
                                  style: AppTextStyles.text12.copyWith(
                                    color: AppColors.subTextColor,
                                    height: 1.5,
                                  ),
                                ),
                                AppSpaces.vSpace14,
                                CustomButton(
                                  text: 'Raise Support Ticket',
                                  isGradient: true,
                                  icon: Icon(
                                    Icons.support_agent_rounded,
                                    color: AppColors.white,
                                    size: 18.sp,
                                  ),
                                  onPressed: controller.openSupportTickets,
                                ),
                                AppSpaces.vSpace12,
                                SettingsNavTile(
                                  icon: Icons.email_outlined,
                                  iconBgColor: AppColors.litePrimary
                                      .withValues(alpha: 0.35),
                                  iconColor: AppColors.primary,
                                  title: 'Email Support',
                                  subtitle:
                                      'reception@softechbusinessservices.com',
                                  onTap: () => controller.launchEmail(
                                    'reception@softechbusinessservices.com',
                                    subject: 'AMS 2 Support Request',
                                  ),
                                ),
                                const SettingsDivider(),
                                SettingsNavTile(
                                  icon: Icons.phone_outlined,
                                  iconBgColor: AppColors.liteSecondary
                                      .withValues(alpha: 0.45),
                                  iconColor: AppColors.secondary,
                                  title: 'Call Helpdesk',
                                  subtitle: '(051) 2308311',
                                  onTap: () =>
                                      controller.makePhoneCall('0512308311'),
                                ),
                              ],
                            ),
                          ),

                          AppSpaces.vSpace16,

                          // Frequently Asked Questions
                          SettingsSectionCard(
                            title: 'Frequently Asked Questions',
                            children: List.generate(controller.helpFaqs.length, (
                              index,
                            ) {
                              final item = controller.helpFaqs[index];
                              return Column(
                                children: [
                                  Obx(() {
                                    final isExpanded =
                                        controller.expandedFaqIndex.value ==
                                        index;
                                    return InkWell(
                                      onTap: () => controller.toggleFaq(index),
                                      borderRadius: BorderRadius.circular(10.r),
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical: 6.h,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    item.question,
                                                    style: AppTextStyles.text14
                                                        .copyWith(
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: AppColors
                                                              .textColor,
                                                        ),
                                                  ),
                                                ),
                                                AppSpaces.hSpace8,
                                                Icon(
                                                  isExpanded
                                                      ? Icons
                                                          .keyboard_arrow_up_rounded
                                                      : Icons
                                                          .keyboard_arrow_down_rounded,
                                                  size: 20.sp,
                                                  color: AppColors.secondary,
                                                ),
                                              ],
                                            ),
                                            if (isExpanded) ...[
                                              AppSpaces.vSpace8,
                                              Text(
                                                item.answer,
                                                style: AppTextStyles.text12
                                                    .copyWith(
                                                      color: AppColors
                                                          .subTextColor,
                                                      height: 1.5,
                                                    ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    );
                                  }),
                                  if (index < controller.helpFaqs.length - 1)
                                    const SettingsDivider(),
                                ],
                              );
                            }),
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
