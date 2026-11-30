import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../api/app_preferences.dart';
import '../../../api/exception_handler.dart';
import '../../../core/services/permission_service.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../model/money_request_model.dart';
import '../repo/money_request_repo.dart';

class MoneyRequestController extends GetxController {
  final MoneyRequestRepo repo;

  MoneyRequestController({required this.repo});

  // Module & Permission State
  final RxBool isLoansModuleActive = true.obs;
  final RxBool isAccessRestricted = false.obs;
  final RxString errorTitle = 'Access Restricted'.obs;
  final RxString accessRestrictedMessage = ''.obs;
  final RxString targetEmployeeId = ''.obs;
  final RxString targetEmployeeName = ''.obs;

  // View & Action States
  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isDetailsLoading = false.obs;
  final RxBool isCancelling = false.obs;

  // Filter Pill ('all', 'loan', 'advance', 'expense')
  final RxString selectedFilterKind = 'all'.obs;

  // Data Observables
  final RxList<MoneyRequestTypeModel> requestTypes =
      <MoneyRequestTypeModel>[].obs;
  final RxList<ExpenseCategoryModel> expenseCategories =
      <ExpenseCategoryModel>[].obs;
  final RxList<MoneyRequestItemModel> moneyRequests =
      <MoneyRequestItemModel>[].obs;
  final Rxn<MoneyRequestItemModel> selectedRequest =
      Rxn<MoneyRequestItemModel>();

  // Application Form Observables & Controllers
  final Rxn<MoneyRequestTypeModel> selectedFormType =
      Rxn<MoneyRequestTypeModel>();
  final TextEditingController amountController = TextEditingController();
  final TextEditingController instalmentsController = TextEditingController();
  final TextEditingController reasonController = TextEditingController();
  final TextEditingController cancelReasonController = TextEditingController();
  final RxList<ExpenseDraftLine> draftExpenseLines = <ExpenseDraftLine>[].obs;

  // Scroll Controller
  final ScrollController scrollController = ScrollController();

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
    _checkModuleGate();
    loadLoansData();
  }

  @override
  void onClose() {
    amountController.dispose();
    instalmentsController.dispose();
    reasonController.dispose();
    cancelReasonController.dispose();
    scrollController.dispose();
    super.onClose();
  }

  bool get _isFromKiosk =>
      AppPreferences.isKioskProvisioned &&
      Get.arguments is Map &&
      (Get.arguments as Map)['fromKiosk'] == true;

  /// Verifies if 'loans_expenses' module is enabled in active subscription and money.view permission
  void _checkModuleGate() {
    if (_isFromKiosk || targetEmployeeId.value.isNotEmpty) {
      isLoansModuleActive.value = true;
      isAccessRestricted.value = false;
      accessRestrictedMessage.value = '';
      return;
    }
    final hasModule = AppPreferences.hasModule('loans_expenses');
    final hasPermission = AppPreferences.hasPermission(AppPermissions.moneyView);
    isLoansModuleActive.value = hasModule && hasPermission;
    if (!isLoansModuleActive.value) {
      isAccessRestricted.value = true;
      errorTitle.value = 'Access Restricted';
      accessRestrictedMessage.value = !hasModule
          ? 'The Money Requests module is not enabled for your company.'
          : 'You do not have permission to access Money Requests.';
    }
  }

  /// Whether current user has permission to manage/approve money requests
  bool get canManageMoney => AppPreferences.hasPermission(AppPermissions.moneyManage);

  /// Loads available types, categories, and historical requests
  Future<void> loadLoansData() async {
    _checkModuleGate();
    if (!isLoansModuleActive.value) return;

    try {
      isLoading.value = true;
      isAccessRestricted.value = false;
      accessRestrictedMessage.value = '';

      final empId = targetEmployeeId.value.isNotEmpty
          ? targetEmployeeId.value
          : null;

      if (empId != null) {
        final requests = await repo.fetchMoneyRequests(employeeId: empId);
        moneyRequests.assignAll(requests);
        return;
      }

      final isCompany = AppPreferences.isCompanyMode;

      final results = await Future.wait([
        repo.fetchMoneyRequestTypes(),
        if (!isCompany) repo.fetchMoneyRequests() else Future.value(<MoneyRequestItemModel>[]),
      ]);

      final metaResponse = results[0] as MoneyRequestTypesResponse?;
      if (metaResponse != null) {
        requestTypes.assignAll(metaResponse.types);
        expenseCategories.assignAll(metaResponse.categories);
        if (selectedFormType.value == null && metaResponse.types.isNotEmpty) {
          selectedFormType.value = metaResponse.types.first;
        }
      }

      final requests = results[1] as List<MoneyRequestItemModel>;
      moneyRequests.assignAll(requests);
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
          : 'Failed to load money requests.';
    } catch (_) {
      // Clean fallback handled via CustomStateView
    } finally {
      isLoading.value = false;
    }
  }

  /// Filtered list based on selected kind tab
  List<MoneyRequestItemModel> get filteredRequests {
    if (selectedFilterKind.value == 'all') {
      return moneyRequests;
    }
    return moneyRequests
        .where((r) => r.typeKind.toLowerCase() == selectedFilterKind.value)
        .toList();
  }

  void setFilterKind(String kind) {
    selectedFilterKind.value = kind;
  }

  /// Fetches comprehensive details of a money request for modal audit
  Future<MoneyRequestItemModel?> fetchDetails(String id) async {
    try {
      isDetailsLoading.value = true;
      final details = await repo.fetchMoneyRequestDetails(id);
      selectedRequest.value = details;
      return details;
    } finally {
      isDetailsLoading.value = false;
    }
  }

  /// Adds a draft expense line in the creation modal
  void addExpenseLine({
    required String categoryId,
    required String categoryName,
    required String spentOn,
    required String amount,
    required String note,
    File? receiptFile,
  }) {
    draftExpenseLines.add(
      ExpenseDraftLine(
        categoryId: categoryId,
        categoryName: categoryName,
        spentOn: spentOn,
        amount: amount,
        note: note,
        receiptFile: receiptFile,
      ),
    );
  }

  void removeExpenseLine(int index) {
    if (index >= 0 && index < draftExpenseLines.length) {
      draftExpenseLines.removeAt(index);
    }
  }

  /// Submits new loan, advance or expense claim
  Future<bool> submitRequest() async {
    if (!PermissionService.verifyAction(
      AppPermissions.moneyView,
      actionName: 'submit money request',
    )) {
      return false;
    }

    final type = selectedFormType.value;
    if (type == null) {
      CustomSnackbar.showError(message: 'Please select a request type.');
      return false;
    }

    // Validation for loan / advance amount
    if (!type.hasLines) {
      final amount = amountController.text.trim();
      if (amount.isEmpty || (double.tryParse(amount) ?? 0) <= 0) {
        CustomSnackbar.showError(
            message: 'Please enter a valid requested amount.');
        return false;
      }
    } else {
      if (draftExpenseLines.isEmpty) {
        CustomSnackbar.showError(
            message: 'Please add at least one expense line.');
        return false;
      }
    }

    int? instalments;
    if (type.repayable) {
      instalments = int.tryParse(instalmentsController.text.trim());
      if (instalments == null || instalments <= 0) {
        CustomSnackbar.showError(
            message: 'Please enter valid number of instalments.');
        return false;
      }
      if (type.maxInstalments != null && instalments > type.maxInstalments!) {
        CustomSnackbar.showError(
            message:
                'Instalments cannot exceed ${type.maxInstalments} months.');
        return false;
      }
    }

    try {
      isSubmitting.value = true;
      final result = await repo.submitMoneyRequest(
        typeId: type.id,
        amount: !type.hasLines ? amountController.text.trim() : null,
        instalments: instalments,
        reason: reasonController.text.trim(),
        expenseLines: type.hasLines ? draftExpenseLines.toList() : null,
      );

      if (result != null) {
        moneyRequests.insert(0, result);
        CustomSnackbar.showSuccess(
          message: 'Your money request was submitted for approval.',
        );
        resetForm();
        return true;
      }
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  /// Cancels / withdraws pending request
  Future<bool> cancelRequest(String id) async {
    if (!PermissionService.verifyAction(
      AppPermissions.moneyView,
      actionName: 'cancel money request',
    )) {
      return false;
    }
    try {
      isCancelling.value = true;
      final success = await repo.cancelMoneyRequest(
        id,
        reason: cancelReasonController.text.trim(),
      );

      if (success) {
        final index = moneyRequests.indexWhere((r) => r.id == id);
        if (index != -1) {
          final old = moneyRequests[index];
          moneyRequests[index] = MoneyRequestItemModel(
            id: old.id,
            employeeName: old.employeeName,
            typeId: old.typeId,
            typeName: old.typeName,
            typeKind: old.typeKind,
            typeKindLabel: old.typeKindLabel,
            amount: old.amount,
            currency: old.currency,
            amountText: old.amountText,
            status: 'cancelled',
            statusLabel: 'Cancelled',
            tone: 'slate',
            source: old.source,
            sourceLabel: old.sourceLabel,
            reason: old.reason,
            requestedAt: old.requestedAt,
            repayable: old.repayable,
            instalments: old.instalments,
            instalmentAmount: old.instalmentAmount,
            instalmentText: old.instalmentText,
            balance: old.balance,
            balanceText: old.balanceText,
            payout: old.payout,
            closedOn: old.closedOn,
            cancelReason: cancelReasonController.text.trim(),
          );
        }
        cancelReasonController.clear();
        CustomSnackbar.showSuccess(
          message: 'Request was successfully withdrawn.',
        );
        return true;
      }
      return false;
    } finally {
      isCancelling.value = false;
    }
  }

  void resetForm() {
    amountController.clear();
    instalmentsController.clear();
    reasonController.clear();
    draftExpenseLines.clear();
  }
}
