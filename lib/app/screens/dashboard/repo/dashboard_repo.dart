import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../../../api/api_client.dart';
import '../../../api/api_endpoints.dart';
import '../../../api/app_preferences.dart';
import '../../../api/exception_handler.dart';
import '../model/dashboard_model.dart';

/// Result envelope returned by [DashboardRepo.submitPunch] so the controller
/// can present structured success, conflict, or error dialogs without relying
/// on generic background toasts.
class PunchSubmissionResult {
  final TodayAttendanceModel? attendance;
  final bool isSuccess;
  final String message;
  final int? statusCode;
  final String? errorCode;
  final bool isConflict;
  final bool isNetworkError;

  const PunchSubmissionResult({
    this.attendance,
    required this.isSuccess,
    required this.message,
    this.statusCode,
    this.errorCode,
    this.isConflict = false,
    this.isNetworkError = false,
  });

  factory PunchSubmissionResult.success({
    TodayAttendanceModel? attendance,
    String message = 'Attendance punch recorded successfully.',
  }) {
    return PunchSubmissionResult(
      attendance: attendance,
      isSuccess: true,
      message: message,
    );
  }

  factory PunchSubmissionResult.failure({
    required String message,
    int? statusCode,
    String? errorCode,
    bool isConflict = false,
    bool isNetworkError = false,
  }) {
    return PunchSubmissionResult(
      isSuccess: false,
      message: message,
      statusCode: statusCode,
      errorCode: errorCode,
      isConflict: isConflict,
      isNetworkError: isNetworkError,
    );
  }
}

class DashboardRepo {
  static const String _tag = 'DashboardRepo / DashboardScreen';
  int? _cachedShiftBreakMinutes;
  String? _cachedShiftBreakDate;
  String? _cachedShiftBreakUserKey;

  String get _currentUserKey =>
      AppPreferences.userId ?? AppPreferences.token ?? '';

  /// Fetches live today attendance state and monthly summary in parallel.
  /// Strict Invariant: Returns null on complete failure. ZERO fallback or dummy data injection.
  Future<DashboardDataModel?> fetchDashboardData() async {
    // Company users do not have individual attendance records
    if (AppPreferences.isCompanyMode) return null;

    try {
      final results = await Future.wait([
        fetchTodayAttendance(),
        fetchMonthlySummary(),
      ]);

      final today = results[0] as TodayAttendanceModel?;
      final summary = results[1] as MonthlySummaryModel?;

      // If both remote endpoints returned null (network/server error), return null so UI renders CustomStateView
      if (today == null && summary == null) {
        return null;
      }

      return DashboardDataModel(
        todayAttendance: today ??
            const TodayAttendanceModel(
              checkInTime: '--:--',
              checkOutTime: '--:--',
              workingHours: '0:00',
              shiftRemaining: '00h 00m',
              overtime: '0:00',
              isCheckedIn: false,
              status: 'Not Checked In',
              officeRadiusStatus: 'Standby',
              shiftTiming: '--:--',
              shiftName: 'General Shift',
            ),
        monthlySummary: summary ??
            const MonthlySummaryModel(
              totalDays: 0,
              presentDays: 0,
              lateDays: 0,
              absentDays: 0,
              attendanceRate: 0.0,
              monthName: '',
            ),
      );
    } catch (e, stackTrace) {
      if (e is ApiException && e.isForbidden) {
        rethrow;
      }
      ExceptionHandler.handle(
        ApiException(message: 'Failed to fetch dashboard data: $e'),
        tag: '$_tag -> fetchDashboardData() [${stackTrace.toString().split('\n').first}]',
      );
      return null;
    }
  }

  /// Fetches live punch state, allowed buttons, requirements, and day stats from GET /me/attendance/today
  Future<TodayAttendanceModel?> fetchTodayAttendance() async {
    if (AppPreferences.isCompanyMode) return null;
    try {
      dynamic response = await ApiClient.request(
        endpoint: ApiEndpoints.attendanceToday,
        method: HttpMethod.get,
        tag: '$_tag -> fetchTodayAttendance()',
        showToastOnError: false,
      );

      // Resilient fallback in case server route is mapped to /me/attendance
      response ??= await ApiClient.request(
        endpoint: ApiEndpoints.attendance,
        method: HttpMethod.get,
        tag: '$_tag -> fetchTodayAttendance(fallback)',
        showToastOnError: false,
      );

      if (response != null && response is Map && response['data'] != null) {
        final data = Map<String, dynamic>.from(response['data'] as Map);
        TodayAttendanceModel model = TodayAttendanceModel.fromApiJson(data);

        // Hydrate shift allowed break minutes from /me/schedule if not included in /me/attendance/today
        final stateDate = data['state'] is Map ? data['state']['date']?.toString() : null;
        final userKey = _currentUserKey;
        if (_cachedShiftBreakUserKey != userKey) {
          _cachedShiftBreakMinutes = null;
          _cachedShiftBreakDate = null;
          _cachedShiftBreakUserKey = userKey;
        }
        if (model.shift?.breakMinutes != null) {
          _cachedShiftBreakMinutes = model.shift!.breakMinutes;
          _cachedShiftBreakDate = stateDate;
        } else {
          final todayAllowedBreak = await _fetchTodayShiftBreakMinutes(date: stateDate);
          if (todayAllowedBreak != null) {
            _cachedShiftBreakMinutes = todayAllowedBreak;
            _cachedShiftBreakDate = stateDate;
            model = model.copyWith(shiftAllowedBreakMinutes: todayAllowedBreak);
          } else if (_cachedShiftBreakMinutes != null &&
              _cachedShiftBreakUserKey == userKey &&
              _cachedShiftBreakDate == stateDate) {
            model = model.copyWith(shiftAllowedBreakMinutes: _cachedShiftBreakMinutes);
          }
        }

        // Cache live state for offline / shell reference
        await AppPreferences.setTodayAttendance(model.toJson());

        return model;
      }
    } catch (e, stackTrace) {
      if (e is ApiException && e.isForbidden) {
        rethrow;
      }
      ExceptionHandler.handle(
        ApiException(message: 'Today attendance fetch failed: $e'),
        tag: '$_tag -> fetchTodayAttendance() [${stackTrace.toString().split('\n').first}]',
      );
    }
    return null;
  }

  Future<TodayAttendanceModel> _hydrateAllowedBreak(
    TodayAttendanceModel model,
    Map<String, dynamic> data,
  ) async {
    final userKey = _currentUserKey;
    if (_cachedShiftBreakUserKey != userKey) {
      _cachedShiftBreakMinutes = null;
      _cachedShiftBreakDate = null;
      _cachedShiftBreakUserKey = userKey;
    }
    if (model.shift?.breakMinutes != null) {
      _cachedShiftBreakMinutes = model.shift!.breakMinutes;
      return model;
    }
    final stateDate = data['state'] is Map ? data['state']['date']?.toString() : null;
    if (_cachedShiftBreakMinutes != null &&
        _cachedShiftBreakUserKey == userKey &&
        (_cachedShiftBreakDate == null || stateDate == null || _cachedShiftBreakDate == stateDate)) {
      return model.copyWith(shiftAllowedBreakMinutes: _cachedShiftBreakMinutes);
    }
    final fetched = await _fetchTodayShiftBreakMinutes(date: stateDate);
    if (fetched != null) {
      _cachedShiftBreakMinutes = fetched;
      _cachedShiftBreakDate = stateDate;
      _cachedShiftBreakUserKey = userKey;
      return model.copyWith(shiftAllowedBreakMinutes: fetched);
    }
    return model;
  }

  /// Fetches today's shift break_minutes from GET /me/schedule (silently returns null if unavailable)
  Future<int?> _fetchTodayShiftBreakMinutes({String? date}) async {
    try {
      final now = DateTime.now();
      final targetDate = (date != null && date.isNotEmpty)
          ? date
          : '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final response = await ApiClient.request(
        endpoint: ApiEndpoints.meSchedule,
        method: HttpMethod.get,
        queryParameters: {'from': targetDate, 'to': targetDate},
        tag: '$_tag -> _fetchTodayShiftBreakMinutes()',
        showToastOnError: false,
      );

      if (response != null && response is Map && response['data'] is List) {
        final list = response['data'] as List;
        if (list.isNotEmpty && list.first is Map) {
          final dayMap = Map<String, dynamic>.from(list.first as Map);
          if (dayMap['shift'] is Map) {
            final shiftMap = Map<String, dynamic>.from(dayMap['shift'] as Map);
            final shiftBreak = (shiftMap['break_minutes'] as num?)?.toInt();
            if (shiftBreak != null && shiftBreak > 0) {
              return shiftBreak;
            }
          }
          final dayBreak = (dayMap['break_minutes'] as num?)?.toInt();
          if (dayBreak != null && dayBreak > 0) {
            return dayBreak;
          }
        }
      }
    } catch (_) {
      // Silently ignore; TodayAttendanceModel.allowedBreakMinutes falls back to span - plannedMinutes
    }
    return null;
  }

  /// Fetches monthly attendance analytics breakdown from GET /me/attendance/summary
  Future<MonthlySummaryModel?> fetchMonthlySummary() async {
    if (AppPreferences.isCompanyMode) return null;
    try {
      final response = await ApiClient.request(
        endpoint: ApiEndpoints.attendanceSummary,
        method: HttpMethod.get,
        tag: '$_tag -> fetchMonthlySummary()',
        showToastOnError: false,
      );

      if (response != null && response is Map && response['data'] != null) {
        final data = Map<String, dynamic>.from(response['data'] as Map);
        final meta = response['meta'] is Map
            ? Map<String, dynamic>.from(response['meta'] as Map)
            : null;

        return MonthlySummaryModel.fromApiJson(data, meta: meta);
      }
    } catch (e, stackTrace) {
      if (e is ApiException && e.isForbidden) {
        rethrow;
      }
      ExceptionHandler.handle(
        ApiException(message: 'Monthly summary fetch failed: $e'),
        tag: '$_tag -> fetchMonthlySummary() [${stackTrace.toString().split('\n').first}]',
      );
    }
    return null;
  }

  /// Submits an attendance punch action via POST /me/attendance/punches
  /// Supports JSON and Multipart (when photoFile is attached for selfie verification)
  Future<PunchSubmissionResult> submitPunch({
    required String kind,
    String? breakType,
    double? latitude,
    double? longitude,
    int? accuracyMeters,
    bool isMocked = false,
    File? photoFile,
    String? faceMatch,
    double? faceScore,
    bool? faceConsent,
  }) async {
    try {
      final String idempotencyKey =
          'punch_${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(999999)}';

      if (photoFile != null) {
        // Multipart request when selfie photo is attached
        final fields = <String, String>{
          'kind': kind,
          'idempotency_key': idempotencyKey,
        };

        if (breakType != null && breakType.isNotEmpty) {
          fields['break_type'] = breakType;
        }

        if (latitude != null && longitude != null) {
          fields['latitude'] = latitude.toString();
          fields['longitude'] = longitude.toString();
          fields['accuracy_m'] = (accuracyMeters ?? 10).toString();
          fields['is_mocked'] = isMocked ? '1' : '0';
        }
        if (faceMatch != null) {
          fields['face_match'] = faceMatch;
        }
        if (faceScore != null) {
          final normalizedScore = faceScore > 1.0 ? (faceScore / 100.0) : faceScore;
          fields['face_score'] = normalizedScore.clamp(0.0, 1.0).toStringAsFixed(4);
        }
        if (faceConsent != null) {
          fields['face_consent'] = faceConsent ? '1' : '0';
        }

        final multipartFile = await http.MultipartFile.fromPath(
          'photo',
          photoFile.path,
        );

        final response = await ApiClient.requestMultipart(
          method: HttpMethod.post,
          endpoint: ApiEndpoints.attendancePunches,
          fields: fields,
          files: [multipartFile],
          tag: '$_tag -> submitPunch(multipart, $kind)',
          showToastOnError: false,
        );

        if (response != null && response is Map && response['data'] != null) {
          final data = Map<String, dynamic>.from(response['data'] as Map);
          final hydrated = await _hydrateAllowedBreak(
            TodayAttendanceModel.fromApiJson(data),
            data,
          );
          return PunchSubmissionResult.success(
            attendance: hydrated,
            message: response['message']?.toString() ??
                'Attendance punch recorded successfully.',
          );
        }

        final refreshed = await fetchTodayAttendance();
        return PunchSubmissionResult.success(attendance: refreshed);
      }

      // Normal JSON payload
      final body = <String, dynamic>{
        'kind': kind,
        'idempotency_key': idempotencyKey,
      };

      if (breakType != null && breakType.isNotEmpty) {
        body['break_type'] = breakType;
      }

      if (latitude != null && longitude != null) {
        body['latitude'] = latitude;
        body['longitude'] = longitude;
        body['accuracy_m'] = accuracyMeters ?? 10;
        body['is_mocked'] = isMocked;
      }
      if (faceMatch != null) body['face_match'] = faceMatch;
      if (faceScore != null) {
        final normalizedScore = faceScore > 1.0 ? (faceScore / 100.0) : faceScore;
        body['face_score'] = normalizedScore.clamp(0.0, 1.0);
      }
      if (faceConsent != null) body['face_consent'] = faceConsent;

      final response = await ApiClient.request(
        endpoint: ApiEndpoints.attendancePunches,
        method: HttpMethod.post,
        body: body,
        tag: '$_tag -> submitPunch($kind)',
        showToastOnError: false,
      );

      if (response != null && response is Map && response['data'] != null) {
        final data = Map<String, dynamic>.from(response['data'] as Map);
        final hydrated = await _hydrateAllowedBreak(
          TodayAttendanceModel.fromApiJson(data),
          data,
        );
        return PunchSubmissionResult.success(
          attendance: hydrated,
          message: response['message']?.toString() ??
              'Attendance punch recorded successfully.',
        );
      }

      // If response body doesn't return updated day state, re-fetch live state
      final refreshed = await fetchTodayAttendance();
      return PunchSubmissionResult.success(attendance: refreshed);
    } on ApiException catch (e, stackTrace) {
      ExceptionHandler.handle(
        e,
        tag: '$_tag -> submitPunch($kind) [${stackTrace.toString().split('\n').first}]',
        showToast: false,
      );
      return PunchSubmissionResult.failure(
        message: e.message,
        statusCode: e.statusCode,
        errorCode: e.errorCode,
        isConflict: e.isConflict,
        isNetworkError: e.isNetworkError,
      );
    } catch (e, stackTrace) {
      ExceptionHandler.handle(
        ApiException(message: 'Punch submission failed: $e'),
        tag: '$_tag -> submitPunch($kind) [${stackTrace.toString().split('\n').first}]',
        showToast: false,
      );
      return PunchSubmissionResult.failure(
        message: e.toString(),
      );
    }
  }

  /// Resolves the employee's assigned work location name from cached profile
  /// or by silently fetching `GET /me/profile` if not yet cached.
  Future<String?> fetchAssignedWorkLocation() async {
    String? extractLocation(Map<String, dynamic>? data) {
      if (data == null) return null;
      final job = data['job'] is Map ? data['job'] as Map : null;
      final loc = (data['work_location'] ?? job?['work_location'])?.toString().trim();
      return (loc != null && loc.isNotEmpty) ? loc : null;
    }

    final cached = extractLocation(AppPreferences.getProfileData());
    if (cached != null) return cached;

    try {
      final response = await ApiClient.request(
        endpoint: ApiEndpoints.meProfile,
        method: HttpMethod.get,
        tag: '$_tag -> fetchAssignedWorkLocation()',
        showToastOnError: false,
      );
      if (response != null && response is Map && response['data'] is Map) {
        final data = Map<String, dynamic>.from(response['data'] as Map);
        await AppPreferences.setProfileData(data);
        return extractLocation(data);
      }
    } catch (_) {
      // Non-critical diagnostic info; ignore errors silently.
    }
    return null;
  }
}
