import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/utils/app_colors.dart';
import '../../../core/utils/app_spaces.dart';
import '../../../core/utils/app_text_styles.dart';
import '../model/onboarding_page_model.dart';

/// Modern onboarding slide with real-time scroll-driven scale/parallax motion.
class OnboardingSlideCard extends StatelessWidget {
  final OnboardingPageModel page;
  final int stepIndex;
  final PageController pageController;

  const OnboardingSlideCard({
    super.key,
    required this.page,
    required this.stepIndex,
    required this.pageController,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pageController,
      builder: (context, child) {
        double delta = 0.0;
        if (pageController.hasClients && pageController.position.haveDimensions) {
          final currentPage =
              pageController.page ?? pageController.initialPage.toDouble();
          delta = (currentPage - stepIndex).clamp(-1.0, 1.0);
        }
        final absDelta = delta.abs();
        final scale = 1.0 - (absDelta * 0.08);
        final opacity = (1.0 - (absDelta * 0.45)).clamp(0.0, 1.0);
        final textOffsetX = delta * -28.w;

        return LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 8.h),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight:
                      (constraints.maxHeight - 16.h).clamp(0.0, double.infinity),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Scale-Animated Artwork Stage (15.r + 3.w Teal Accent)
                    Opacity(
                      opacity: opacity,
                      child: Transform.scale(
                        scale: scale,
                        child: Container(
                          width: double.infinity,
                          height: 300.h,
                          decoration: BoxDecoration(
                            color: AppColors.secondary,
                            borderRadius: BorderRadius.circular(15.r),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.07),
                                blurRadius: 32.r,
                                offset: Offset(0, 14.h),
                              ),
                            ],
                          ),
                          padding: EdgeInsets.only(bottom: 3.w),
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.cardBackground,
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(15.r),
                                topRight: Radius.circular(15.r),
                                bottomLeft: Radius.circular(12.r),
                                bottomRight: Radius.circular(12.r),
                              ),
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 14.h,
                            ),
                            child: Center(
                              child: Padding(
                                padding: EdgeInsets.all(14.w),
                                child: Image.asset(
                                  page.imagePath,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    AppSpaces.vSpace32,

                    // 2. Parallax Editorial Typography
                    Opacity(
                      opacity: opacity,
                      child: Transform.translate(
                        offset: Offset(textOffsetX, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Signature Minimalist Teal Accent Bar
                            Container(
                              width: 32.w,
                              height: 3.5.h,
                              decoration: BoxDecoration(
                                color: AppColors.secondary,
                                borderRadius: BorderRadius.circular(4.r),
                              ),
                            ),

                            AppSpaces.vSpace16,

                            // Headline
                            Text(
                              page.title,
                              style: AppTextStyles.text28.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                                height: 1.15,
                                letterSpacing: -0.8,
                              ),
                            ),

                            AppSpaces.vSpace12,

                            // Body
                            Text(
                              page.body,
                              style: AppTextStyles.text16.copyWith(
                                fontWeight: FontWeight.w400,
                                color: AppColors.subTextColor,
                                height: 1.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
