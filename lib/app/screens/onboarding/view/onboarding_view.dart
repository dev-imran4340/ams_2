import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../core/assets/app_images.dart';
import '../../../core/utils/app_colors.dart';
import '../../../core/utils/app_text_styles.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/network_boundary_wrapper.dart';
import '../../../core/widgets/themed_logo.dart';
import '../components/onboarding_slide_card.dart';
import '../controller/onboarding_controller.dart';

class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    return NetworkBoundaryWrapper(
      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.liteSecondary.withValues(alpha: 0.45),
                AppColors.backgroundColor,
                AppColors.white,
                AppColors.litePrimary.withValues(alpha: 0.35),
              ],
              stops: const [0.0, 0.35, 0.68, 1.0],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              // Subtle Top-Right & Bottom-Left Ambient Radial Accents
              Positioned(
                top: -110.h,
                right: -80.w,
                child: Container(
                  width: 280.w,
                  height: 280.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.liteSecondary.withValues(alpha: 0.4),
                        AppColors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -120.h,
                left: -90.w,
                child: Container(
                  width: 260.w,
                  height: 260.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.litePrimary.withValues(alpha: 0.22),
                        AppColors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              SafeArea(
                child: Column(
                  children: [
                    // Minimal Header: Softech Logo + Hairline Skip Pill
                    Padding(
                      padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 8.h),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          ThemedLogo(
                            assetPath: AppImages.logo,
                            height: 28.h,
                            fit: BoxFit.contain,
                          ),
                          Obx(() {
                            final isLast = controller.isLastPage;
                            return AnimatedOpacity(
                              opacity: isLast ? 0.0 : 1.0,
                              duration: const Duration(milliseconds: 200),
                              child: IgnorePointer(
                                ignoring: isLast || controller.isLoading.value,
                                child: InkWell(
                                  onTap: controller.completeOnboarding,
                                  borderRadius: BorderRadius.circular(20.r),
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 14.w,
                                      vertical: 7.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.cardBackground
                                          .withValues(alpha: 0.85),
                                      borderRadius: BorderRadius.circular(20.r),
                                      border: Border.all(
                                        color: AppColors.borderColor,
                                        width: 1.w,
                                      ),
                                    ),
                                    child: Text(
                                      'Skip',
                                      style: AppTextStyles.text12.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.subTextColor,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),

                    // Swipeable Slides with Real-Time Parallax
                    Expanded(
                      child: NotificationListener<ScrollStartNotification>(
                        onNotification: (notification) {
                          if (notification.dragDetails != null) {
                            controller.cancelAutoPlay();
                          }
                          return false;
                        },
                        child: PageView.builder(
                          controller: controller.pageController,
                          physics: const BouncingScrollPhysics(),
                          itemCount: controller.pages.length,
                          onPageChanged: controller.onPageChanged,
                          itemBuilder: (context, index) {
                            return OnboardingSlideCard(
                              page: controller.pages[index],
                              stepIndex: index,
                              pageController: controller.pageController,
                            );
                          },
                        ),
                      ),
                    ),

                    // Modern Bottom Dock: Pill Indicators + Circular Progress-Ring Next CTA
                    Padding(
                      padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 22.h),
                      child: Obx(() {
                        final current = controller.currentIndex.value;
                        final total = controller.pages.length;
                        final isLast = controller.isLastPage;
                        final isBusy = controller.isLoading.value;
                        final progress = (current + 1) / total;

                        return AnimatedSwitcher(
                          duration: const Duration(milliseconds: 280),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          child: isLast
                              ? CustomButton(
                                  key: const ValueKey('getting_started_btn'),
                                  text: 'Getting Started',
                                  width: double.infinity,
                                  height: 54.h,
                                  borderRadius: 16.r,
                                  isGradient: true,
                                  isLoading: isBusy,
                                  onPressed: isBusy
                                      ? null
                                      : controller.completeOnboarding,
                                  icon: Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 20.sp,
                                    color: AppColors.white,
                                  ),
                                )
                              : Row(
                                  key: const ValueKey('progress_cta_row'),
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    // Sleek Pill Indicators
                                    Row(
                                      children: List.generate(total, (index) {
                                        final isActive = index == current;
                                        return GestureDetector(
                                          onTap: () =>
                                              controller.goToPage(index),
                                          behavior: HitTestBehavior.opaque,
                                          child: Padding(
                                            padding: EdgeInsets.symmetric(
                                              vertical: 8.h,
                                            ),
                                            child: AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 260,
                                              ),
                                              curve: Curves.easeOutCubic,
                                              margin:
                                                  EdgeInsets.only(right: 6.w),
                                              width: isActive ? 28.w : 8.w,
                                              height: 7.h,
                                              decoration: BoxDecoration(
                                                color: isActive
                                                    ? AppColors.secondary
                                                    : AppColors.litePrimary
                                                        .withValues(alpha: 0.45),
                                                borderRadius:
                                                    BorderRadius.circular(10.r),
                                              ),
                                            ),
                                          ),
                                        );
                                      }),
                                    ),

                                    // Circular Progress Ring + Gradient Next Button
                                    SizedBox(
                                      width: 66.w,
                                      height: 66.w,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          SizedBox(
                                            width: 66.w,
                                            height: 66.w,
                                            child: TweenAnimationBuilder<double>(
                                              tween: Tween<double>(
                                                begin: 0.0,
                                                end: progress,
                                              ),
                                              duration: const Duration(
                                                milliseconds: 320,
                                              ),
                                              curve: Curves.easeOutCubic,
                                              builder: (context, value, _) {
                                                return CircularProgressIndicator(
                                                  value: value,
                                                  strokeWidth: 2.5.w,
                                                  backgroundColor:
                                                      AppColors.borderColor,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                          Color>(
                                                    AppColors.secondary,
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                          Container(
                                            width: 52.w,
                                            height: 52.w,
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [
                                                  AppColors.primary,
                                                  AppColors.secondary,
                                                ],
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                              ),
                                              shape: BoxShape.circle,
                                              boxShadow: [
                                                BoxShadow(
                                                  color: AppColors.secondary
                                                      .withValues(alpha: 0.3),
                                                  blurRadius: 12.r,
                                                  offset: Offset(0, 5.h),
                                                ),
                                              ],
                                            ),
                                            child: Material(
                                              color: AppColors.transparent,
                                              child: InkWell(
                                                onTap: isBusy
                                                    ? null
                                                    : controller.nextPage,
                                                customBorder:
                                                    const CircleBorder(),
                                                child: Center(
                                                  child: Icon(
                                                    Icons.arrow_forward_rounded,
                                                    size: 22.sp,
                                                    color: AppColors.white,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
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
      ),
    );
  }
}
