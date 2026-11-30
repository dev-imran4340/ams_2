import '../../../api/api_client.dart';
import '../../../api/api_endpoints.dart';
import '../../../api/exception_handler.dart';
import '../model/asset_model.dart';

class AssetRepo {
  final String _tag = 'AssetRepo / AssetsScreen';

  /// GET /me/assets or /employees/{id}/assets
  /// Fetches equipment and company hardware assigned to the employee.
  /// Zero Dummy / Fallback Policy: Returns live mapped model list or null on error.
  Future<List<AssetAssignmentModel>?> fetchAssets({String? employeeId}) async {
    final methodTag = '$_tag -> fetchAssets(${employeeId ?? "me"})';
    try {
      final response = await ApiClient.request(
        endpoint: employeeId != null && employeeId.isNotEmpty
            ? ApiEndpoints.employeeAssets(employeeId)
            : ApiEndpoints.meAssets,
        method: HttpMethod.get,
        tag: methodTag,
        showToastOnError: false,
      );

      if (response != null && response is Map<String, dynamic>) {
        final rawData = response['data'];
        if (rawData is List) {
          return rawData
              .whereType<Map<String, dynamic>>()
              .map((item) => AssetAssignmentModel.fromJson(item))
              .toList();
        }
      }
      return null;
    } on ApiException catch (e) {
      if ((employeeId != null && employeeId.isNotEmpty) ||
          e.statusCode == 403 ||
          e.statusCode == 404) {
        rethrow;
      }
      return null;
    } catch (e, stackTrace) {
      ExceptionHandler.handle(
        ApiException(message: 'Failed to fetch assigned assets: $e'),
        tag: '$methodTag [${stackTrace.toString().split('\n').first}]',
        showToast: false,
      );
      return null;
    }
  }

  /// POST /me/assets/{assignment}/acknowledge
  /// Confirms receipt of equipment in employee custody (204 No Content).
  Future<bool> acknowledgeAsset(String assignmentId) async {
    final methodTag = '$_tag -> acknowledgeAsset($assignmentId)';
    try {
      final response = await ApiClient.request(
        endpoint: ApiEndpoints.meAssetAcknowledge(assignmentId),
        method: HttpMethod.post,
        tag: methodTag,
        showToastOnError: true,
      );

      // 204 or 200 is success
      return response != null;
    } catch (e, stackTrace) {
      ExceptionHandler.handle(
        ApiException(message: 'Failed to acknowledge asset receipt: $e'),
        tag: '$methodTag [${stackTrace.toString().split('\n').first}]',
        showToast: true,
      );
      return false;
    }
  }
}
