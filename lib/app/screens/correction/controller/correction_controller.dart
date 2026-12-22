import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_colors.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../routes/app_routes.dart';
import '../../index/controller/index_controller.dart';
import '../model/correction_model.dart';
import '../repo/correction_repo.dart';
import '../view/components/correction_time_picker_dialog.dart';

class CorrectionController extends GetxController {
  final CorrectionRepo repo;

  CorrectionController({required this.repo});

  // Global Form Key for strict client-side validation
  final formKey = GlobalKey<FormState>();

  // State Observables
  final RxBool isSubmitting = false.obs;
  final RxnString lastSubmittedRequestId = RxnString();

  // Initial date passed via Get.arguments (null when opened directly -> defaults to Today)
  DateTime? _initialArgumentDate;

  // Attendance Correction Form Observables (matching POST /me/attendance/corrections)
  static const int maxPunchesPerRequest = 10;
  final Rxn<DateTime> selectedDate = Rxn<DateTime>();
  final RxString selectedKind =
      'in'.obs; // 'in', 'out', 'break_start', 'break_end'
  final RxBool isPunchTypeExpanded = false.obs;
  final Rx<TimeOfDay> selectedTime =
      const TimeOfDay(hour: 9, minute: 0).obs;
  final RxBool isNextDay = false.obs;
  final RxList<AttendanceCorrectionPunchAddModel> punchesToAdd =
      <AttendanceCorrectionPunchAddModel>[].obs;
  final RxInt reasonCharCount = 0.obs;

  // Form Controllers
  late final TextEditingController remarksController;
  late final FocusNode remarksFocusNode;

  // Quick preset reasons to accelerate user submission
  final List<String> quickReasons = const [
    'Biometric Scanner Issue',
    'Forgot to Punch',
    'Client Site / Field Duty',
    'System / Power Outage',
    'Shift Timing Adjusted',
  ];

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];

  /// Lightweight date formatter for UI labels
  static String formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')} ${_months[dt.month - 1]} ${dt.year}';
  }

  /// Relative date label (Today, Yesterday, or formatted date)
  static String formatRelativeDate(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(target).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return formatDate(dt);
  }

  /// ISO 8601 date formatter required by backend (YYYY-MM-DD)
  static String formatDateIso(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  /// 24-hour time formatter required by backend (HH:MM, 00:00 to 23:59)
  static String formatTime24h(TimeOfDay t) {
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  /// Format TimeOfDay into readable 12-hour string for display
  static String formatTime12h(TimeOfDay t) {
    final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final minute = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '${hour.toString().padLeft(2, '0')}:$minute $period';
  }

  @override
  void onInit() {
    super.onInit();
    remarksController = TextEditingController();
    remarksFocusNode = FocusNode();

    remarksController.addListener(() {
      reasonCharCount.value = remarksController.text.length;
    });

    // Read optional date passed from Attendance History card; default to Today
    final args = Get.arguments;
    DateTime? passedDate;
    if (args is Map && args['date'] != null) {
      final rawDate = args['date'];
      if (rawDate is DateTime) {
        passedDate = rawDate;
      } else {
        passedDate = DateTime.tryParse(rawDate.toString());
      }
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (passedDate != null) {
      final normalized =
          DateTime(passedDate.year, passedDate.month, passedDate.day);
      _initialArgumentDate = normalized.isAfter(today) ? today : normalized;
    }

    selectedDate.value = _initialArgumentDate ?? now;
    _clampSelectedTimeIfToday();

    // Zero unnecessary pre-fetch API calls for instant loading
  }

  @override
  void onClose() {
    remarksController.dispose();
    remarksFocusNode.dispose();
    super.onClose();
  }

  /// Date selection picker (strictly prevents future dates per doc/api.md)
  Future<void> pickDate(BuildContext context) async {
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    final initial = selectedDate.value ?? now.subtract(const Duration(days: 1));

    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: now.subtract(const Duration(days: 60)),
      lastDate: now, // Strictly prevents future dates per doc/api.md
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: AppColors.white,
              surface: AppColors.cardBackground,
              onSurface: AppColors.textColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      selectedDate.value = picked;
      _clampSelectedTimeIfToday();
    }
  }

  /// True when the currently selected correction date is today (local device date)
  bool get isSelectedDateToday {
    final dt = selectedDate.value ?? DateTime.now();
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  static int _toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  /// Ensures selectedTime never exceeds the current local time when date is today
  void _clampSelectedTimeIfToday() {
    if (!isSelectedDateToday) return;
    final nowTime = TimeOfDay.now();
    if (_toMinutes(selectedTime.value) > _toMinutes(nowTime)) {
      selectedTime.value = nowTime;
    }
  }

  /// Time picker for punch timing.
  /// Restricts selectable times up to current time (`TimeOfDay.now()`) when date is today.
  Future<void> pickTime(BuildContext context) async {
    HapticFeedback.selectionClick();
    final restrictToNow = isSelectedDateToday;
    if (restrictToNow) {
      _clampSelectedTimeIfToday();
    }

    final picked = await CorrectionTimePickerDialog.show(
      context,
      initialTime: selectedTime.value,
      restrictToCurrentTime: restrictToNow,
    );

    if (picked != null) {
      if (isSelectedDateToday) {
        final nowTime = TimeOfDay.now();
        selectedTime.value =
            _toMinutes(picked) > _toMinutes(nowTime) ? nowTime : picked;
      } else {
        selectedTime.value = picked;
      }
    }
  }

  /// Sets quick preset reason into text field
  void setQuickReason(String reason) {
    HapticFeedback.selectionClick();
    remarksController.text = reason;
    remarksController.selection = TextSelection.fromPosition(
      TextPosition(offset: reason.length),
    );
  }

  /// Navigates user to Requests & Approvals screen (Tab: 'requests')
  void navigateToApprovals() {
    HapticFeedback.selectionClick();
    if (Get.isRegistered<IndexController>()) {
      final indexCtrl = Get.find<IndexController>();
      if (!indexCtrl.openTabByKey('requests')) {
        Get.toNamed(Routes.APPROVALS);
      }
      Get.back();
    } else {
      Get.toNamed(Routes.LEAVE);
    }
  }

  /// Adds the current punch configuration to the staged list (max 10 per doc/api.md)
  void addCurrentPunchToList() {
    HapticFeedback.selectionClick();
    if (isSelectedDateToday &&
        !isNextDay.value &&
        _toMinutes(selectedTime.value) > _toMinutes(TimeOfDay.now())) {
      CustomSnackbar.showError(
        title: 'Invalid Time',
        message: 'Cannot select a future time for today.',
      );
      _clampSelectedTimeIfToday();
      return;
    }
    if (punchesToAdd.length >= maxPunchesPerRequest) {
      CustomSnackbar.showInfo(
        message: 'Maximum $maxPunchesPerRequest punches allowed per request.',
      );
      return;
    }

    final time24 = formatTime24h(selectedTime.value);
    final candidate = AttendanceCorrectionPunchAddModel(
      time: time24,
      kind: selectedKind.value,
      nextDay: isNextDay.value,
    );

    final isDuplicate = punchesToAdd.any(
      (p) =>
          p.time == candidate.time &&
          p.kind == candidate.kind &&
          p.nextDay == candidate.nextDay,
    );
    if (isDuplicate) {
      CustomSnackbar.showInfo(
        message: 'This punch is already in the list.',
      );
      return;
    }

    punchesToAdd.add(candidate);
  }

  /// Removes a staged punch at [index]
  void removePunchAt(int index) {
    if (index < 0 || index >= punchesToAdd.length) return;
    HapticFeedback.selectionClick();
    punchesToAdd.removeAt(index);
  }

  /// Human-readable label for a punch kind
  static String formatPunchKindLabel(String kind) {
    switch (kind) {
      case 'in':
        return 'Check-In';
      case 'out':
        return 'Check-Out';
      case 'break_start':
        return 'Break In';
      case 'break_end':
        return 'Break Out';
      default:
        return kind;
    }
  }

  /// Selects punch kind and auto-collapses the expandable selector
  void selectPunchKind(String kind) {
    HapticFeedback.selectionClick();
    selectedKind.value = kind;
    isPunchTypeExpanded.value = false;
  }

  /// Toggles the expandable punch kind selector
  void togglePunchTypeExpanded() {
    HapticFeedback.selectionClick();
    isPunchTypeExpanded.value = !isPunchTypeExpanded.value;
  }

  /// Resets the form so user can submit another correction
  void resetForm() {
    HapticFeedback.selectionClick();
    lastSubmittedRequestId.value = null;
    remarksController.clear();
    punchesToAdd.clear();
    selectedDate.value = _initialArgumentDate ?? DateTime.now();
    selectedKind.value = 'in';
    isPunchTypeExpanded.value = false;
    selectedTime.value = const TimeOfDay(hour: 9, minute: 0);
    isNextDay.value = false;
    _clampSelectedTimeIfToday();
  }

  /// Submits the attendance correction form via POST /me/attendance/corrections
  Future<void> submitForm([BuildContext? context]) async {
    if (isSubmitting.value) return;

    // Validate with FormState
    if (formKey.currentState != null && !formKey.currentState!.validate()) {
      final fieldCtx = remarksFocusNode.context;
      if (fieldCtx != null) {
        Scrollable.ensureVisible(
          fieldCtx,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
      remarksFocusNode.requestFocus();
      return;
    }

    final reason = remarksController.text.trim();
    if (reason.isEmpty) {
      CustomSnackbar.showError(
        title: 'Reason Required',
        message: 'Please provide justification for this adjustment.',
      );
      remarksFocusNode.requestFocus();
      return;
    }

    if (punchesToAdd.isEmpty &&
        isSelectedDateToday &&
        !isNextDay.value &&
        _toMinutes(selectedTime.value) > _toMinutes(TimeOfDay.now())) {
      CustomSnackbar.showError(
        title: 'Invalid Time',
        message: 'Cannot submit a future punch time for today.',
      );
      _clampSelectedTimeIfToday();
      return;
    }

    try {
      isSubmitting.value = true;
      HapticFeedback.mediumImpact();

      final dt = selectedDate.value ?? DateTime.now();
      final dateIso = formatDateIso(dt);
      final time24 = formatTime24h(selectedTime.value);

      final List<AttendanceCorrectionPunchAddModel> addList =
          punchesToAdd.isNotEmpty
              ? punchesToAdd.toList()
              : [
                  AttendanceCorrectionPunchAddModel(
                    time: time24,
                    kind: selectedKind.value,
                    nextDay: isNextDay.value,
                  ),
                ];

      final requestModel = AttendanceCorrectionSubmitModel(
        date: dateIso,
        add: addList,
        reason: reason,
      );

      final response = await repo.submitAttendanceCorrection(requestModel);

      if (response != null) {
        final reqId = response['data']?['id']?.toString() ??
            'REQ-${DateTime.now().millisecondsSinceEpoch.toString().substring(9)}';

        lastSubmittedRequestId.value = reqId;

        remarksController.clear();
        punchesToAdd.clear();
        CustomSnackbar.showSuccess(
          title: 'Correction Submitted',
          message:
              'Attendance correction request (#${reqId.length > 8 ? reqId.substring(reqId.length - 8) : reqId}) sent to approvals inbox!',
        );
      }
    } finally {
      isSubmitting.value = false;
    }
  }
}
