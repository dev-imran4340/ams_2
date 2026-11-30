import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../../api/api_client.dart';
import '../../../api/api_endpoints.dart';
import '../../../api/app_preferences.dart';
import '../../../api/exception_handler.dart';
import '../model/document_model.dart';

class DocumentRepo {
  final String _originTag = 'DocumentRepo / DocumentsScreen';

  /// GET /me/documents or /employees/{id}/documents
  /// Fetches employee's central document repository: files, expiring, policiesToAccept, letters, letterRequests, requestableLetters
  Future<MeDocumentsModel> fetchMeDocuments({String? employeeId}) async {
    final methodTag = '$_originTag -> fetchMeDocuments(${employeeId ?? "me"})';
    try {
      final response = await ApiClient.request(
        method: HttpMethod.get,
        endpoint: employeeId != null && employeeId.isNotEmpty
            ? ApiEndpoints.employeeDocuments(employeeId)
            : ApiEndpoints.meDocuments,
        tag: methodTag,
        showToastOnError: false,
      );

      if (response != null && response['data'] is Map<String, dynamic>) {
        return MeDocumentsModel.fromJson(response['data'] as Map<String, dynamic>);
      }
      return const MeDocumentsModel();
    } on ApiException catch (e) {
      if ((employeeId != null && employeeId.isNotEmpty) ||
          e.statusCode == 403 ||
          e.statusCode == 404) {
        rethrow;
      }
      return const MeDocumentsModel();
    } catch (e, stackTrace) {
      ExceptionHandler.handle(
        ApiException(message: 'Failed to fetch personal documents: $e'),
        tag: '$methodTag [${stackTrace.toString().split('\n').first}]',
        showToast: false,
      );
      return const MeDocumentsModel();
    }
  }

  /// GET /company-documents
  /// Fetches published and active company documents/handbooks
  Future<List<CompanyDocumentListItemModel>> fetchCompanyDocuments() async {
    final methodTag = '$_originTag -> fetchCompanyDocuments()';
    try {
      final response = await ApiClient.request(
        method: HttpMethod.get,
        endpoint: ApiEndpoints.companyDocuments,
        tag: methodTag,
      );

      if (response != null && response['data'] is List) {
        return (response['data'] as List)
            .whereType<Map<String, dynamic>>()
            .map((item) => CompanyDocumentListItemModel.fromJson(item))
            .toList();
      }
      return const [];
    } catch (e, stackTrace) {
      ExceptionHandler.handle(
        ApiException(message: 'Failed to fetch company documents: $e'),
        tag: '$methodTag [${stackTrace.toString().split('\n').first}]',
        showToast: false,
      );
      return const [];
    }
  }

  /// GET /company-documents/{id}
  /// Fetches full policy entry with current_version and versions list
  Future<CompanyDocumentDetailsModel?> fetchCompanyDocumentDetails(String id) async {
    final methodTag = '$_originTag -> fetchCompanyDocumentDetails($id)';
    try {
      final response = await ApiClient.request(
        method: HttpMethod.get,
        endpoint: ApiEndpoints.companyDocumentDetails(id),
        tag: methodTag,
      );

      if (response != null && response['data'] is Map<String, dynamic>) {
        return CompanyDocumentDetailsModel.fromJson(response['data'] as Map<String, dynamic>);
      }
      return null;
    } catch (e, stackTrace) {
      ExceptionHandler.handle(
        ApiException(message: 'Failed to fetch company document details: $e'),
        tag: '$methodTag [${stackTrace.toString().split('\n').first}]',
        showToast: true,
      );
      return null;
    }
  }

  /// POST /company-documents/{id}/acknowledge
  /// Submits electronic acknowledgment for the policy's current version
  Future<CompanyDocumentDetailsModel?> acknowledgePolicy(String id) async {
    final methodTag = '$_originTag -> acknowledgePolicy($id)';
    try {
      final response = await ApiClient.request(
        method: HttpMethod.post,
        endpoint: ApiEndpoints.companyDocumentAcknowledge(id),
        tag: methodTag,
      );

      if (response != null && response['data'] is Map<String, dynamic>) {
        return CompanyDocumentDetailsModel.fromJson(response['data'] as Map<String, dynamic>);
      }
      return null;
    } catch (e, stackTrace) {
      ExceptionHandler.handle(
        ApiException(message: 'Failed to acknowledge policy: $e'),
        tag: '$methodTag [${stackTrace.toString().split('\n').first}]',
        showToast: true,
      );
      return null;
    }
  }

  /// POST /me/letter-requests
  /// Submits a request for an official company letter (template + purpose)
  Future<LetterRequestItemModel?> requestLetter({
    required String templateId,
    required String purpose,
  }) async {
    final methodTag = '$_originTag -> requestLetter()';
    try {
      final response = await ApiClient.request(
        method: HttpMethod.post,
        endpoint: ApiEndpoints.meLetterRequests,
        body: {
          'template': templateId,
          'purpose': purpose,
        },
        tag: methodTag,
      );

      if (response != null && response['data'] is Map<String, dynamic>) {
        return LetterRequestItemModel.fromJson(response['data'] as Map<String, dynamic>);
      }
      return null;
    } catch (e, stackTrace) {
      ExceptionHandler.handle(
        ApiException(message: 'Failed to submit letter request: $e'),
        tag: '$methodTag [${stackTrace.toString().split('\n').first}]',
        showToast: true,
      );
      return null;
    }
  }

  /// GET /letters/{id}
  /// Fetches single official issued letter details with cleaned HTML body
  /// Adheres strictly to Zero Dummy Policy & Mandatory Origin Tagging
  Future<IssuedLetterItemModel?> fetchLetterDetails(String id) async {
    final methodTag = '$_originTag -> fetchLetterDetails($id)';
    try {
      final response = await ApiClient.request(
        method: HttpMethod.get,
        endpoint: ApiEndpoints.letterDetails(id),
        tag: methodTag,
        showToastOnError: true,
      );

      if (response != null && response['data'] is Map<String, dynamic>) {
        return IssuedLetterItemModel.fromJson(
          response['data'] as Map<String, dynamic>,
        );
      }
      return null;
    } catch (e, stackTrace) {
      ExceptionHandler.handle(
        ApiException(message: 'Failed to fetch letter details: $e'),
        tag: '$methodTag [${stackTrace.toString().split('\n').first}]',
        showToast: true,
      );
      return null;
    }
  }

  /// Downloads and caches an issued letter PDF (GET /letters/{id}/pdf)
  Future<File?> downloadLetterPdf(String letterId, {String? reference}) async {
    final methodTag = '$_originTag -> downloadLetterPdf($letterId)';
    try {
      String cleanBase = ApiEndpoints.baseUrl;
      if (cleanBase.endsWith('/')) {
        cleanBase = cleanBase.substring(0, cleanBase.length - 1);
      }
      final url = Uri.parse('$cleanBase${ApiEndpoints.letterPdf(letterId)}');

      final headers = <String, String>{
        'Accept': 'application/pdf',
        'X-App-Version': '2.0.0',
      };
      final token = AppPreferences.token;
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.get(url, headers: headers).timeout(
        const Duration(seconds: 30),
      );

      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        final dir = await getApplicationDocumentsDirectory();
        final sanitized = (reference ?? 'Letter_$letterId')
            .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
        final file = File('${dir.path}/$sanitized.pdf');
        await file.writeAsBytes(response.bodyBytes, flush: true);
        return file;
      } else {
        throw ApiException(
          message: 'Failed to download letter PDF (HTTP ${response.statusCode})',
          statusCode: response.statusCode,
        );
      }
    } catch (e, stackTrace) {
      ExceptionHandler.handle(
        ApiException(message: 'Letter download error: $e'),
        tag: '$methodTag [${stackTrace.toString().split('\n').first}]',
        showToast: true,
      );
      return null;
    }
  }

  /// Downloads personal uploaded document file (GET /me/documents/files/{id})
  Future<File?> downloadDocumentFile(String fileId, {required String fileName}) async {
    final methodTag = '$_originTag -> downloadDocumentFile($fileId)';
    try {
      String cleanBase = ApiEndpoints.baseUrl;
      if (cleanBase.endsWith('/')) {
        cleanBase = cleanBase.substring(0, cleanBase.length - 1);
      }
      final url = Uri.parse('$cleanBase${ApiEndpoints.meDocumentFile(fileId)}');

      final headers = <String, String>{
        'Accept': '*/*',
        'X-App-Version': '2.0.0',
      };
      final token = AppPreferences.token;
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.get(url, headers: headers).timeout(
        const Duration(seconds: 30),
      );

      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        final dir = await getApplicationDocumentsDirectory();
        final sanitized = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
        final file = File('${dir.path}/$sanitized');
        await file.writeAsBytes(response.bodyBytes, flush: true);
        return file;
      } else {
        throw ApiException(
          message: 'Failed to download document (HTTP ${response.statusCode})',
          statusCode: response.statusCode,
        );
      }
    } catch (e, stackTrace) {
      ExceptionHandler.handle(
        ApiException(message: 'Document download error: $e'),
        tag: '$methodTag [${stackTrace.toString().split('\n').first}]',
        showToast: true,
      );
      return null;
    }
  }

  /// Downloads company document file.
  /// Tries authenticated API endpoint (/company-documents/{id}/versions/{version}/file) first,
  /// then falls back to library URL (https://ams-hrpayroll.com/documents/library/{id}/versions/{versionId}).
  Future<File?> downloadCompanyPolicyFile(
    String id,
    int version, {
    String? versionId,
    required String fileName,
  }) async {
    final resolvedVersionId =
        (versionId != null && versionId.trim().isNotEmpty)
            ? versionId.trim()
            : version.toString();
    final methodTag =
        '$_originTag -> downloadCompanyPolicyFile($id, $version, $resolvedVersionId)';
    try {
      String cleanBase = ApiEndpoints.baseUrl;
      if (cleanBase.endsWith('/')) {
        cleanBase = cleanBase.substring(0, cleanBase.length - 1);
      }

      final headers = <String, String>{
        'Accept': 'application/pdf, */*',
        'X-App-Version': '2.0.0',
      };
      final token = AppPreferences.token;
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final candidateUrls = <Uri>[
        Uri.parse('$cleanBase${ApiEndpoints.companyDocumentVersionFile(id, version)}'),
        if (resolvedVersionId != version.toString())
          Uri.parse('$cleanBase/company-documents/$id/versions/$resolvedVersionId/file'),
        Uri.parse(ApiEndpoints.companyDocumentLibraryFile(id, resolvedVersionId)),
      ];

      for (final url in candidateUrls) {
        try {
          final response = await http.get(url, headers: headers).timeout(
            const Duration(seconds: 30),
          );
          final contentType =
              response.headers['content-type']?.toLowerCase() ?? '';
          final isHtml = contentType.contains('text/html');

          if (response.statusCode == 200 &&
              response.bodyBytes.isNotEmpty &&
              !isHtml) {
            final dir = await getApplicationDocumentsDirectory();
            var sanitized =
                fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
            if (!sanitized.contains('.')) {
              if (contentType.contains('png')) {
                sanitized = '$sanitized.png';
              } else if (contentType.contains('jpeg') ||
                  contentType.contains('jpg')) {
                sanitized = '$sanitized.jpg';
              } else {
                sanitized = '$sanitized.pdf';
              }
            }
            final file = File('${dir.path}/$sanitized');
            await file.writeAsBytes(response.bodyBytes, flush: true);
            return file;
          }
        } catch (_) {
          // Try next candidate URL
        }
      }
      return null;
    } catch (e, stackTrace) {
      ExceptionHandler.handle(
        ApiException(message: 'Policy file download error: $e'),
        tag: '$methodTag [${stackTrace.toString().split('\n').first}]',
        showToast: false,
      );
      return null;
    }
  }
}
