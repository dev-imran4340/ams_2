import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../api/exception_handler.dart';
import '../../../core/utils/app_colors.dart';
import '../../../core/utils/app_spaces.dart';
import '../../../core/utils/app_text_styles.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../routes/app_routes.dart';
import '../../../services/location_service.dart';
import '../model/settings_model.dart';
import '../repo/settings_repo.dart';

/// Controller for Settings, About Us, Help, and Privacy Policy screens.
class SettingsController extends GetxController with WidgetsBindingObserver {
  final SettingsRepo repo;

  SettingsController({required this.repo});

  final RxBool isLoading = false.obs;
  final RxBool isUpdatingLocation = false.obs;
  final RxBool notificationsEnabled = true.obs;
  final RxBool locationEnabled = true.obs;

  /// Expanded FAQ index on the Help screen (-1 = none expanded)
  final RxInt expandedFaqIndex = 0.obs;

  final List<HelpFaqItem> helpFaqs = const [
    HelpFaqItem(
      question: 'How do I mark my daily attendance?',
      answer:
          'Go to the Home tab and tap Check In. Depending on your company policy, you may be asked to verify your location (geofence), scan the workplace QR code, or complete a quick face match.',
    ),
    HelpFaqItem(
      question: 'Why does face verification fail sometimes?',
      answer:
          'Ensure you are in a well-lit area, hold the phone at eye level, and keep your face centered inside the guide frame without sunglasses or masks.',
    ),
    HelpFaqItem(
      question: 'How can I fix a missed check-in or check-out?',
      answer:
          'Open Attendance History or Attendance Actions and submit an Attendance Correction request with the reason. Your manager or HR will review it in the Approvals inbox.',
    ),
    HelpFaqItem(
      question: 'How do I view or download my monthly payslip?',
      answer:
          'Open the My Payslips section from the dashboard or drawer, select the month, and tap View / Download PDF.',
    ),
    HelpFaqItem(
      question: 'What if I am outside the office geofence?',
      answer:
          'If your role is restricted to an office location, check-in is only allowed within the authorized radius. Contact your HR administrator if you are working remotely or on an official site visit.',
    ),
  ];

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    loadSettings();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      syncLocationState();
    }
  }

  /// Loads persisted preferences and syncs dynamic OS location state.
  Future<void> loadSettings() async {
    try {
      isLoading.value = true;
      final prefs = await repo.loadPreferences();
      notificationsEnabled.value = prefs.notificationsEnabled;
      locationEnabled.value = prefs.locationEnabled;
    } finally {
      isLoading.value = false;
    }
  }

  /// Re-syncs the Location toggle with OS permission + app-level preference.
  Future<void> syncLocationState() async {
    final prefs = await repo.loadPreferences();
    locationEnabled.value = prefs.locationEnabled;
  }

  /// Toggles notifications globally (default ON; suppresses alerts & unregisters push token when OFF).
  Future<void> toggleNotifications(bool val) async {
    HapticFeedback.selectionClick();
    notificationsEnabled.value = val;
    final ok = await repo.setNotificationsEnabled(val);
    if (!ok) {
      notificationsEnabled.value = !val;
      return;
    }
    CustomSnackbar.showSuccess(
      title: 'Notifications',
      message: val
          ? 'Notifications enabled. You will receive workplace alerts.'
          : 'Notifications disabled. Alerts are muted.',
    );
  }

  /// Dynamically toggles location access for attendance & verification.
  Future<void> toggleLocation(bool val) async {
    if (isUpdatingLocation.value) return;
    HapticFeedback.selectionClick();

    if (!val) {
      await repo.setLocationEnabledPref(false);
      locationEnabled.value = false;
      CustomSnackbar.showInfo(
        title: 'Location Disabled',
        message:
            'Location is turned off. You will be prompted to enable it when punching.',
      );
      return;
    }

    try {
      isUpdatingLocation.value = true;
      final status = await repo.requestOsLocationStatus();

      if (status == LocationResultStatus.success) {
        await repo.setLocationEnabledPref(true);
        locationEnabled.value = true;
        CustomSnackbar.showSuccess(
          title: 'Location Enabled',
          message: 'Location access is active for attendance verification.',
        );
        return;
      }

      await repo.setLocationEnabledPref(false);
      locationEnabled.value = false;

      if (status == LocationResultStatus.serviceDisabled) {
        final open = await _showPermissionPromptDialog(
          title: 'Enable Location Services',
          message:
              'Device GPS is turned off. Please enable Location Services in system settings.',
          buttonText: 'Open Settings',
        );
        if (open) await repo.openLocationSettings();
      } else if (status == LocationResultStatus.permissionDeniedForever ||
          status == LocationResultStatus.preciseRequired) {
        final open = await _showPermissionPromptDialog(
          title: 'Location Permission Required',
          message: status == LocationResultStatus.preciseRequired
              ? 'Precise location is required for attendance. Enable "Use precise location" in App Settings.'
              : 'Location permission is permanently denied. Allow "While Using App" in App Settings.',
          buttonText: 'App Settings',
        );
        if (open) await repo.openAppSettings();
      } else {
        CustomSnackbar.showError(
          title: 'Permission Denied',
          message:
              'Location permission is required to enable attendance location.',
        );
      }
    } finally {
      isUpdatingLocation.value = false;
    }
  }

  Future<bool> _showPermissionPromptDialog({
    required String title,
    required String message,
    required String buttonText,
  }) async {
    final result = await Get.dialog<bool>(
      Dialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18.r),
        ),
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48.r,
                height: 48.r,
                decoration: BoxDecoration(
                  color: AppColors.liteSecondary.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.location_on_rounded,
                  size: 24.sp,
                  color: AppColors.secondary,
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
                style: AppTextStyles.text12.copyWith(
                  color: AppColors.subTextColor,
                  height: 1.45,
                ),
              ),
              AppSpaces.vSpace18,
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Get.back(result: false),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: AppColors.borderColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                      ),
                      child: Text(
                        'Cancel',
                        style: AppTextStyles.text12.copyWith(
                          color: AppColors.subTextColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  AppSpaces.hSpace10,
                  Expanded(
                    child: CustomButton(
                      text: buttonText,
                      isGradient: true,
                      onPressed: () => Get.back(result: true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return result == true;
  }

  void toggleFaq(int index) {
    HapticFeedback.selectionClick();
    expandedFaqIndex.value = expandedFaqIndex.value == index ? -1 : index;
  }

  void openNotificationPreferences() =>
      Get.toNamed(Routes.NOTIFICATION_PREFERENCES);
  void openAboutUs() => Get.toNamed(Routes.ABOUT_US);
  void openHelp() => Get.toNamed(Routes.HELP);
  void openPrivacyPolicy() => launchWebsite('https://ams-hrpayroll.com/privacy');
  void openTermsAndConditions() =>
      launchWebsite('https://ams-hrpayroll.com/terms');
  void openSupportTickets() => Get.toNamed(Routes.SUPPORT_TICKETS);

  Future<void> makePhoneCall(String number) async {
    await _launchExternal(
      Uri.parse('tel:$number'),
      tag: 'SettingsController -> makePhoneCall()',
    );
  }

  Future<void> launchEmail(
    String to, {
    String subject = '',
    String body = '',
  }) async {
    await _launchExternal(
      Uri(
        scheme: 'mailto',
        path: to,
        queryParameters: {
          if (subject.isNotEmpty) 'subject': subject,
          if (body.isNotEmpty) 'body': body,
        },
      ),
      tag: 'SettingsController -> launchEmail()',
    );
  }

  Future<void> launchWebsite(String url) async {
    await _launchExternal(
      Uri.parse(url),
      tag: 'SettingsController -> launchWebsite()',
    );
  }

  Future<void> launchMap(String address) async {
    final query = Uri.encodeComponent(address);
    await _launchExternal(
      Uri.parse('https://www.google.com/maps/search/?api=1&query=$query'),
      tag: 'SettingsController -> launchMap()',
    );
  }

  Future<void> _launchExternal(Uri uri, {required String tag}) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        CustomSnackbar.showError(
          title: 'Action Unavailable',
          message: 'Could not open the requested app on this device.',
        );
      }
    } catch (e, stackTrace) {
      ExceptionHandler.handle(
        e,
        tag: '$tag [${stackTrace.toString().split('\n').first}]',
      );
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
