import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../api/app_preferences.dart';
import '../../../api/exception_handler.dart';
import '../../../core/services/permission_service.dart';
import '../model/checklist_model.dart';
import '../repo/checklist_repo.dart';
import '../view/components/checklist_details_bottom_sheet.dart';

class ChecklistController extends GetxController {
  final ChecklistRepo repo;

  ChecklistController({required this.repo});

  // State Observables
  final RxBool isLoading = false.obs;
  final RxBool isAccessRestricted = false.obs;
  final RxString errorTitle = 'Access Restricted'.obs;
  final RxString accessRestrictedMessage = ''.obs;
  final RxString targetEmployeeId = ''.obs;
  final RxString targetEmployeeName = ''.obs;

  bool get canManageOnboarding =>
      AppPreferences.hasPermission(AppPermissions.onboardingManage);

  /// ScrollController to track dynamic background contrast changes
  final ScrollController scrollController = ScrollController();
  final RxDouble scrollOffset = 0.0.obs;

  /// Filter: 'all', 'onboarding', 'offboarding', 'completed'
  final RxString selectedFilter = 'all'.obs;

  final RxList<ChecklistModel> checklists = <ChecklistModel>[].obs;
  final Rxn<ChecklistModel> selectedChecklist = Rxn<ChecklistModel>();

  // Telemetry counts
  int get totalCount => checklists.length;
  int get onboardingCount => checklists.where((c) => c.isOnboarding).length;
  int get offboardingCount => checklists.where((c) => c.isOffboarding).length;
  int get completedCount => checklists.where((c) => c.isCompleted).length;

  /// Filtered list of checklists based on selected telemetry filter
  List<ChecklistModel> get filteredChecklists {
    switch (selectedFilter.value.toLowerCase()) {
      case 'onboarding':
        return checklists.where((c) => c.isOnboarding).toList();
      case 'offboarding':
        return checklists.where((c) => c.isOffboarding).toList();
      case 'completed':
        return checklists.where((c) => c.isCompleted).toList();
      case 'all':
      default:
        return checklists;
    }
  }

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      if (args['employeeId'] != null) {
        targetEmployeeId.value = args['employeeId'].toString();
      }
      if (args['employeeName'] != null) {
        targetEmployeeName.value = args['employeeName'].toString();
      }
    }
    scrollController.addListener(_onScroll);
    loadChecklists();
  }

  void _onScroll() {
    if (scrollController.hasClients) {
      scrollOffset.value = scrollController.offset;
    }
  }

  @override
  void onClose() {
    scrollController.removeListener(_onScroll);
    scrollController.dispose();
    super.onClose();
  }

  /// Loads onboarding and offboarding checklists from repository
  Future<void> loadChecklists({bool isRefresh = false}) async {
    if (targetEmployeeId.value.isEmpty && !canManageOnboarding) {
      isAccessRestricted.value = true;
      errorTitle.value = 'Access Restricted';
      accessRestrictedMessage.value =
          'You do not have permission to view or manage joiner and leaver checklists.';
      return;
    }
    isAccessRestricted.value = false;
    accessRestrictedMessage.value = '';
    try {
      isLoading.value = true;
      final empId = targetEmployeeId.value.isNotEmpty
          ? targetEmployeeId.value
          : null;
      final result = await repo.fetchChecklists(employeeId: empId);
      if (result != null) {
        checklists.assignAll(result);
      } else {
        checklists.clear();
      }
    } on ApiException catch (e) {
      isAccessRestricted.value = true;
      if (e.statusCode == 404) {
        errorTitle.value = 'Not Found';
      } else if (e.statusCode == 403 || e.isForbidden) {
        errorTitle.value = 'Access Restricted';
      } else {
        errorTitle.value = 'Unable to Load';
      }
      accessRestrictedMessage.value = e.message.isNotEmpty
          ? e.message
          : 'Failed to load checklists.';
    } finally {
      isLoading.value = false;
    }
  }

  void setFilter(String filter) {
    if (selectedFilter.value == filter) return;
    HapticFeedback.selectionClick();
    selectedFilter.value = filter;
  }

  void openChecklistDetails(BuildContext context, ChecklistModel item) {
    HapticFeedback.lightImpact();
    selectedChecklist.value = item;
    ChecklistDetailsBottomSheet.show(context, checklist: item);
  }
}
