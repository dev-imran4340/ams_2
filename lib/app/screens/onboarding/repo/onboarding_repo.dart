import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../api/app_preferences.dart';
import '../../../core/assets/app_images.dart';
import '../model/onboarding_page_model.dart';

/// Repository responsible for onboarding slide content and first-install persistence.
class OnboardingRepo {
  /// Returns the onboarding slides in display order.
  List<OnboardingPageModel> getOnboardingSlides() {
    return const [
      OnboardingPageModel(
        title: 'Welcome to AMS',
        body:
            'Your complete Attendance Management & HR Suite by Softech Business Services — built for effortless daily check-ins and real-time team visibility.',
        imagePath: AppImages.softechLogo,
        accentIcon: Icons.business_center_rounded,
      ),
      OnboardingPageModel(
        title: 'Protected by 2FA Security',
        body:
            'Two-Factor Authentication and verified device sessions safeguard every login, keeping company and employee data strictly protected.',
        imagePath: AppImages.onboardingTwoFa,
        accentIcon: Icons.verified_user_rounded,
      ),
      OnboardingPageModel(
        title: 'Instant QR & Face Check-In',
        body:
            'Scan your employee QR card and verify with real-time facial recognition for fast, accurate, and proxy-free attendance.',
        imagePath: AppImages.onboardingFaceAuth,
        accentIcon: Icons.qr_code_scanner_rounded,
      ),
      OnboardingPageModel(
        title: 'Leaves, Payroll & Approvals',
        body:
            'Apply for leaves, track schedules, view payroll slips, and manage approvals in seconds — everything your team needs in one place.',
        imagePath: AppImages.amsLogo,
        accentIcon: Icons.dashboard_customize_rounded,
      ),
    ];
  }

  /// Marks onboarding as seen so it is only shown on first-time app install.
  Future<void> markOnboardingSeen() async {
    const String originTag =
        'OnboardingRepo / OnboardingScreen -> markOnboardingSeen()';
    try {
      await AppPreferences.setHasSeenOnboarding(true);
    } catch (e) {
      if (kDebugMode) {
        Get.log('[$originTag] Error persisting onboarding state: $e');
      }
      rethrow;
    }
  }
}
