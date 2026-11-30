import '../../../api/api_client.dart';
import '../../../api/api_endpoints.dart';
import '../../../api/exception_handler.dart';
import '../model/checklist_model.dart';

/// Repository for Onboarding & Offboarding Checklists (Phase 18)
/// Adheres strictly to .agents/rules/ams.md:
/// - Strict MVVM: UI -> Controller -> Repository -> ApiClient
/// - Mandatory Origin Tagging
/// - Deserializes JSON envelope into strongly-typed models
/// - Zero fallback / dummy data injection
class ChecklistRepo {
  static const String _originTag = 'ChecklistRepo / ChecklistsScreen';

  /// Fetches employee's onboarding and offboarding checklists via GET /me/checklists or /employees/{id}/checklists
  Future<List<ChecklistModel>?> fetchChecklists({String? employeeId}) async {
    final methodTag = '$_originTag -> fetchChecklists(${employeeId ?? "me"})';
    try {
      final response = await ApiClient.request(
        endpoint: employeeId != null && employeeId.isNotEmpty
            ? ApiEndpoints.employeeChecklists(employeeId)
            : ApiEndpoints.meChecklists,
        method: HttpMethod.get,
        tag: methodTag,
        showToastOnError: false,
      );

      if (response != null && response is Map<String, dynamic>) {
        final data = response['data'];
        if (data is List) {
          return data
              .whereType<Map<String, dynamic>>()
              .map((item) => ChecklistModel.fromJson(item))
              .toList();
        }
      }
      return [];
    } on ApiException catch (e) {
      if ((employeeId != null && employeeId.isNotEmpty) ||
          e.statusCode == 403 ||
          e.statusCode == 404) {
        rethrow;
      }
      return null;
    } catch (e, stackTrace) {
      ExceptionHandler.handle(
        ApiException(message: 'Failed to fetch checklists: $e'),
        tag: '$methodTag [${stackTrace.toString().split('\n').first}]',
        showToast: false,
      );
      return null;
    }
  }
}
