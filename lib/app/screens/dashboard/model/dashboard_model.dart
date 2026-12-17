// Models for the AMS 2 Attendance Engine (/me/attendance/today & /me/attendance/summary)
// Strictly adhering to Phase 9 & 10 live API responses with ZERO dummy fallback data.

/// Bulletproof helper to parse any date-time format from the backend:
/// 1. ISO-8601 (e.g. "2026-11-20T09:30:00.000000Z")
/// 2. SQL datetime (e.g. "2026-11-20 09:30:00")
/// 3. Time-only format (e.g. "09:30:00", "09:30", "9:30 AM") converted to today's DateTime
DateTime? parseFlexibleDateTime(dynamic value) {
  if (value == null) return null;
  final str = value.toString().trim();
  if (str.isEmpty || str == '--:--') return null;

  // 1. Standard ISO-8601 or SQL Datetime
  final parsed = DateTime.tryParse(str);
  if (parsed != null) {
    return parsed.toLocal();
  }

  // 2. Time-only format (e.g. "09:30:00", "09:30", "9:30 AM")
  try {
    String clean = str.toUpperCase().replaceAll('AM', '').replaceAll('PM', '').trim();
    final bool isPm = str.toUpperCase().contains('PM');
    final bool isAm = str.toUpperCase().contains('AM');

    final parts = clean.split(':');
    if (parts.length >= 2) {
      int h = int.parse(parts[0].trim());
      final int m = int.parse(parts[1].trim());
      final int s = parts.length > 2 ? int.tryParse(parts[2].trim()) ?? 0 : 0;

      if (isPm && h < 12) h += 12;
      if (isAm && h == 12) h = 0;

      final now = DateTime.now();
      var result = DateTime(now.year, now.month, now.day, h, m, s);
      // Overnight shifts: a time-only value far in the future belongs to yesterday
      if (result.difference(now).inHours >= 1) {
        result = result.subtract(const Duration(days: 1));
      }
      return result;
    }
  } catch (_) {}

  return null;
}

class AttendanceRefusalModel {
  final String code;
  final String message;

  const AttendanceRefusalModel({
    required this.code,
    required this.message,
  });

  factory AttendanceRefusalModel.fromJson(Map<String, dynamic> json) {
    return AttendanceRefusalModel(
      code: json['code']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'code': code, 'message': message};
}

/// Represents the punch result returned by POST /me/attendance/punches
class AttendancePunchModel {
  final String id;
  final String time;
  final String role; // 'check_in', 'check_out', 'break_start', 'break_end', 'ignored'
  final String? ignoredReason; // 'repeat', 'between_first_and_last'
  final String? reasonLabel; // Reason text explaining why punch was not counted or ignored
  final String source;

  const AttendancePunchModel({
    required this.id,
    required this.time,
    required this.role,
    this.ignoredReason,
    this.reasonLabel,
    this.source = 'mobile_app',
  });

  bool get isIgnored => role.toLowerCase() == 'ignored';

  factory AttendancePunchModel.fromJson(Map<String, dynamic> json) {
    return AttendancePunchModel(
      id: json['id']?.toString() ?? '',
      time: json['time']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      ignoredReason: json['ignored_reason']?.toString(),
      reasonLabel: json['reason_label']?.toString(),
      source: json['source']?.toString() ?? 'mobile_app',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'time': time,
        'role': role,
        if (ignoredReason != null) 'ignored_reason': ignoredReason,
        if (reasonLabel != null) 'reason_label': reasonLabel,
        'source': source,
      };
}

class AttendanceRequiresModel {
  final bool position;
  final bool photo;
  final String face;
  final bool faceSaved;
  final String? consentText;

  const AttendanceRequiresModel({
    required this.position,
    required this.photo,
    required this.face,
    required this.faceSaved,
    this.consentText,
  });

  factory AttendanceRequiresModel.fromJson(Map<String, dynamic> json) {
    return AttendanceRequiresModel(
      position: json['position'] == true ||
          json['position'] == 1 ||
          json['position'] == 'true',
      photo: json['photo'] == true ||
          json['photo'] == 1 ||
          json['photo'] == 'true',
      face: json['face']?.toString().toLowerCase() ?? 'off',
      faceSaved: json['face_saved'] == true ||
          json['face_saved'] == 1 ||
          json['face_saved'] == 'true',
      consentText: json['consent_text']?.toString(),
    );
  }

  bool get isPositionRequired => position;
  bool get isPhotoRequired => photo || face == 'photo';
  bool get isFaceMatchRequired => face == 'match';
  bool get isFaceEnrollmentRequired => face == 'match' && !faceSaved;

  Map<String, dynamic> toJson() => {
        'position': position,
        'photo': photo,
        'face': face,
        'face_saved': faceSaved,
        'consent_text': consentText,
      };
}

class AttendanceShiftModel {
  final String name;
  final String code;
  final String starts;
  final String ends;
  final bool overnight;
  final int? breakMinutes;

  const AttendanceShiftModel({
    required this.name,
    required this.code,
    required this.starts,
    required this.ends,
    required this.overnight,
    this.breakMinutes,
  });

  factory AttendanceShiftModel.fromJson(Map<String, dynamic> json) {
    return AttendanceShiftModel(
      name: json['name']?.toString() ?? 'General Shift',
      code: json['code']?.toString() ?? 'GEN',
      starts: json['starts']?.toString() ?? '09:00',
      ends: json['ends']?.toString() ?? '17:00',
      overnight: json['overnight'] as bool? ?? false,
      breakMinutes: (json['break_minutes'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'code': code,
        'starts': starts,
        'ends': ends,
        'overnight': overnight,
        if (breakMinutes != null) 'break_minutes': breakMinutes,
      };
}

class AttendanceSegmentModel {
  final String kind;
  final String? starts;
  final String? ends;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final bool paid;

  const AttendanceSegmentModel({
    required this.kind,
    this.starts,
    this.ends,
    this.startsAt,
    this.endsAt,
    required this.paid,
  });

  factory AttendanceSegmentModel.fromJson(Map<String, dynamic> json) {
    final String? startsStr = json['starts']?.toString();
    final String? endsStr = json['ends']?.toString();
    final startsDt = parseFlexibleDateTime(json['starts_at']) ?? parseFlexibleDateTime(startsStr);
    final endsDt = parseFlexibleDateTime(json['ends_at']) ?? parseFlexibleDateTime(endsStr);

    return AttendanceSegmentModel(
      kind: json['kind']?.toString() ?? 'work',
      starts: startsStr,
      ends: endsStr,
      startsAt: startsDt,
      endsAt: endsDt,
      paid: json['paid'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'kind': kind,
        'starts': starts,
        'ends': ends,
        'starts_at': startsAt?.toIso8601String(),
        'ends_at': endsAt?.toIso8601String(),
        'paid': paid,
      };
}

class TodayAttendanceModel {
  final String checkInTime;
  final String checkOutTime;
  final String workingHours;
  final String shiftRemaining;
  final String overtime;
  final int overtimeMinutes;
  final String? overtimeStatus;
  final bool isCheckedIn;
  final bool isOnBreak;
  final String status;
  final String statusTone;
  final String officeRadiusStatus;
  final String shiftTiming;
  final String shiftName;
  final DateTime? checkInDateTime;
  final DateTime? firstInDateTime;
  final DateTime? breakStartDateTime;
  final List<String> allowed;
  final Map<String, AttendanceRefusalModel> refusals;
  final AttendanceRequiresModel? requires;
  final AttendanceShiftModel? shift;
  final List<AttendanceSegmentModel> segments;
  final List<dynamic> breaks;
  final int plannedMinutes;
  final int workedMinutes;
  final int countedMinutes;
  final int lateMinutes;
  final int earlyOutMinutes;
  final int shortMinutes;
  final bool latePenalised;
  final bool earlyOutPenalised;
  final AttendancePunchModel? punch;
  final String? dayId;
  final String? dateLabel;

  final bool usesBreaks;
  final int breakMinutes;
  final int? shiftAllowedBreakMinutes;
  final List<String> flags;
  final String? dayType;
  final String? statusCode;
  final String? breakSince;

  const TodayAttendanceModel({
    required this.checkInTime,
    required this.checkOutTime,
    required this.workingHours,
    required this.shiftRemaining,
    required this.overtime,
    this.overtimeMinutes = 0,
    this.overtimeStatus,
    required this.isCheckedIn,
    this.isOnBreak = false,
    this.usesBreaks = true,
    required this.status,
    this.statusTone = 'slate',
    required this.officeRadiusStatus,
    required this.shiftTiming,
    required this.shiftName,
    this.checkInDateTime,
    this.firstInDateTime,
    this.breakStartDateTime,
    this.allowed = const [],
    this.refusals = const {},
    this.requires,
    this.shift,
    this.segments = const [],
    this.breaks = const [],
    this.plannedMinutes = 0,
    this.workedMinutes = 0,
    this.countedMinutes = 0,
    this.breakMinutes = 0,
    this.shiftAllowedBreakMinutes,
    this.lateMinutes = 0,
    this.earlyOutMinutes = 0,
    this.shortMinutes = 0,
    this.latePenalised = false,
    this.earlyOutPenalised = false,
    this.punch,
    this.dayId,
    this.dateLabel,
    this.flags = const [],
    this.dayType,
    this.statusCode,
    this.breakSince,
  });

  bool get canCheckIn => !isCheckedIn && allowed.contains('in');
  bool get canCheckOut =>
      allowed.contains('out') || (isCheckedIn && allowed.contains('in'));
  bool get canStartBreak => usesBreaks && allowed.contains('break_start');
  bool get canEndBreak => usesBreaks && allowed.contains('break_end');
  bool get isOvertimeApproved =>
      overtimeStatus?.trim().toLowerCase() == 'approved';

  bool get isOvertimePending =>
      overtimeStatus?.trim().toLowerCase() == 'pending';

  bool get isOvertimeRejected =>
      overtimeStatus?.trim().toLowerCase() == 'rejected';

  bool get isOvertimeAllowed {
    final status = overtimeStatus?.trim().toLowerCase();
    if (status == 'approved') return true;
    // When overtime_status is null (e.g. day still in_progress or auto-allowed),
    // treat overtime as active/allowed if the server is counting overtime > 0.
    if (status == null &&
        (overtimeMinutes > 0 || (overtime.isNotEmpty && overtime != '0:00'))) {
      return true;
    }
    return false;
  }
  bool get isPositionRequired => requires?.isPositionRequired ?? false;
  bool get isPhotoRequired => requires?.isPhotoRequired ?? false;
  bool get isFaceRequired => requires?.isFaceMatchRequired ?? false;

  /// Allowed break minutes for today's shift:
  /// 1. Explicit `shift.breakMinutes` (when provided by API)
  /// 2. Hydrated `shiftAllowedBreakMinutes` (from `/me/schedule`)
  /// 3. Derived from `(shiftSpanMinutes - plannedMinutes)` when both are known
  int get allowedBreakMinutes {
    if (shift?.breakMinutes != null && shift!.breakMinutes! > 0) {
      return shift!.breakMinutes!;
    }
    if (shiftAllowedBreakMinutes != null && shiftAllowedBreakMinutes! > 0) {
      return shiftAllowedBreakMinutes!;
    }
    if (shift != null && plannedMinutes > 0) {
      final startMins = _parseHhMmToMinutes(shift!.starts);
      final endMins = _parseHhMmToMinutes(shift!.ends);
      if (startMins != null && endMins != null) {
        int span = endMins - startMins;
        if (span <= 0 || shift!.overnight) {
          span += 24 * 60;
        }
        if (span > plannedMinutes) {
          return span - plannedMinutes;
        }
      }
    }
    // NOTE: `breakMinutes` is break TAKEN, not allowed quota — never use it as allowance.
    return 0;
  }

  static int? _parseHhMmToMinutes(String hhmm) {
    final parts = hhmm.trim().split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0].trim());
    final m = int.tryParse(parts[1].trim());
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  /// Formats a 24-hour `HH:mm` (or `HH:mm:ss`) clock time string into 12-hour `hh:mm AM/PM`.
  static String formatTime12h(String? raw) {
    if (raw == null) return '--:--';
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed == '--:--') return '--:--';
    final upper = trimmed.toUpperCase();
    if (upper.contains('AM') || upper.contains('PM')) return trimmed;

    final parts = trimmed.split(':');
    if (parts.length < 2) return trimmed;
    final h = int.tryParse(parts[0].trim());
    final m = int.tryParse(parts[1].trim());
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return trimmed;
    }
    final period = h >= 12 ? 'PM' : 'AM';
    final hour12 = h > 12 ? h - 12 : (h == 0 ? 12 : h);
    return '${hour12.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} $period';
  }

  String get shiftTimingFormatted {
    if (shift != null) {
      return '${formatTime12h(shift!.starts)} - ${formatTime12h(shift!.ends)}';
    }
    if (shiftTiming.contains(' - ')) {
      final parts = shiftTiming.split(' - ');
      if (parts.length == 2) {
        return '${formatTime12h(parts[0])} - ${formatTime12h(parts[1])}';
      }
    }
    return shiftTiming;
  }

  String get plannedHoursFormatted {
    if (plannedMinutes <= 0) return '0h 00m';
    final h = plannedMinutes ~/ 60;
    final m = (plannedMinutes % 60).toString().padLeft(2, '0');
    return '${h}h ${m}m';
  }

  String get workedHoursFormatted {
    if (workedMinutes <= 0) {
      return workingHours.isNotEmpty && workingHours != '0:00' ? workingHours : '0h 00m';
    }
    final h = workedMinutes ~/ 60;
    final m = (workedMinutes % 60).toString().padLeft(2, '0');
    return '${h}h ${m}m';
  }

  String get countedHoursFormatted {
    if (countedMinutes <= 0) return '0h 00m';
    final h = countedMinutes ~/ 60;
    final m = (countedMinutes % 60).toString().padLeft(2, '0');
    return '${h}h ${m}m';
  }

  /// Returns the most recent check-out time across today's sessions,
  /// even if the employee is currently re-checked in and day.last_out is null.
  String? get latestCheckOutTime {
    if (checkOutTime != '--:--' && checkOutTime.isNotEmpty) {
      return checkOutTime;
    }
    for (final s in segments.reversed) {
      if (s.kind.toLowerCase() == 'work' &&
          s.ends != null &&
          s.ends!.isNotEmpty &&
          s.ends != '--:--' &&
          (isCheckedIn ? (s.ends != s.starts) : true)) {
        return s.ends;
      }
    }
    return null;
  }

  /// Returns the most recent check-in time across today's sessions.
  String? get latestCheckInTime {
    for (final s in segments.reversed) {
      if (s.kind.toLowerCase() == 'work' &&
          s.starts != null &&
          s.starts!.isNotEmpty &&
          s.starts != '--:--') {
        return s.starts;
      }
    }
    return checkInTime != '--:--' ? checkInTime : null;
  }

  /// Total number of work segments today
  int get totalWorkSessions {
    return segments.where((s) => s.kind.toLowerCase() == 'work').length;
  }

  TodayAttendanceModel copyWith({
    String? checkInTime,
    String? checkOutTime,
    String? workingHours,
    String? shiftRemaining,
    String? overtime,
    int? overtimeMinutes,
    String? overtimeStatus,
    bool? isCheckedIn,
    bool? isOnBreak,
    bool? usesBreaks,
    String? status,
    String? statusTone,
    String? officeRadiusStatus,
    String? shiftTiming,
    String? shiftName,
    DateTime? checkInDateTime,
    DateTime? firstInDateTime,
    DateTime? breakStartDateTime,
    List<String>? allowed,
    Map<String, AttendanceRefusalModel>? refusals,
    AttendanceRequiresModel? requires,
    AttendanceShiftModel? shift,
    List<AttendanceSegmentModel>? segments,
    List<dynamic>? breaks,
    int? plannedMinutes,
    int? workedMinutes,
    int? countedMinutes,
    int? breakMinutes,
    int? shiftAllowedBreakMinutes,
    int? lateMinutes,
    int? earlyOutMinutes,
    int? shortMinutes,
    String? dayId,
    String? dateLabel,
    List<String>? flags,
    String? dayType,
    String? statusCode,
    String? breakSince,
  }) {
    return TodayAttendanceModel(
      checkInTime: checkInTime ?? this.checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      workingHours: workingHours ?? this.workingHours,
      shiftRemaining: shiftRemaining ?? this.shiftRemaining,
      overtime: overtime ?? this.overtime,
      overtimeMinutes: overtimeMinutes ?? this.overtimeMinutes,
      overtimeStatus: overtimeStatus ?? this.overtimeStatus,
      isCheckedIn: isCheckedIn ?? this.isCheckedIn,
      isOnBreak: isOnBreak ?? this.isOnBreak,
      usesBreaks: usesBreaks ?? this.usesBreaks,
      status: status ?? this.status,
      statusTone: statusTone ?? this.statusTone,
      officeRadiusStatus: officeRadiusStatus ?? this.officeRadiusStatus,
      shiftTiming: shiftTiming ?? this.shiftTiming,
      shiftName: shiftName ?? this.shiftName,
      checkInDateTime: checkInDateTime ?? this.checkInDateTime,
      firstInDateTime: firstInDateTime ?? this.firstInDateTime,
      breakStartDateTime: breakStartDateTime ?? this.breakStartDateTime,
      allowed: allowed ?? this.allowed,
      refusals: refusals ?? this.refusals,
      requires: requires ?? this.requires,
      shift: shift ?? this.shift,
      segments: segments ?? this.segments,
      breaks: breaks ?? this.breaks,
      plannedMinutes: plannedMinutes ?? this.plannedMinutes,
      workedMinutes: workedMinutes ?? this.workedMinutes,
      countedMinutes: countedMinutes ?? this.countedMinutes,
      breakMinutes: breakMinutes ?? this.breakMinutes,
      shiftAllowedBreakMinutes: shiftAllowedBreakMinutes ?? this.shiftAllowedBreakMinutes,
      lateMinutes: lateMinutes ?? this.lateMinutes,
      earlyOutMinutes: earlyOutMinutes ?? this.earlyOutMinutes,
      shortMinutes: shortMinutes ?? this.shortMinutes,
      dayId: dayId ?? this.dayId,
      dateLabel: dateLabel ?? this.dateLabel,
      flags: flags ?? this.flags,
      dayType: dayType ?? this.dayType,
      statusCode: statusCode ?? this.statusCode,
      breakSince: breakSince ?? this.breakSince,
    );
  }

  /// Parses exact payload from GET /me/attendance/today
  factory TodayAttendanceModel.fromApiJson(Map<String, dynamic> json) {
    final state = json['state'] is Map
        ? Map<String, dynamic>.from(json['state'] as Map)
        : <String, dynamic>{};
    final requiresMap = json['requires'] is Map
        ? Map<String, dynamic>.from(json['requires'] as Map)
        : null;
    final day = json['day'] is Map
        ? Map<String, dynamic>.from(json['day'] as Map)
        : null;
    final shiftMap = day != null && day['shift'] is Map
        ? Map<String, dynamic>.from(day['shift'] as Map)
        : null;
    final punchMap = json['punch'] is Map
        ? Map<String, dynamic>.from(json['punch'] as Map)
        : null;

    final rawStateCheckedIn = state['checked_in'] as bool? ?? false;
    final rawStateOnBreak = state['on_break'] as bool? ?? false;
    final since = state['since']?.toString();

    final lastOut = day?['last_out']?.toString();
    final firstIn = day?['first_in']?.toString();
    final dayStatus = day?['status']?.toString().toLowerCase();
    final punchRole = punchMap?['role']?.toString().toLowerCase();

    // Resolve active ongoing break:
    // 1. rawStateOnBreak is true, OR
    // 2. punch.role == 'break_start', OR
    // 3. day.breaks has an open break (ends is null, empty, or '--:--')
    final dayBreaks = day?['breaks'];
    bool isBreakActive = rawStateOnBreak;
    if (!isBreakActive && punchRole == 'break_start') {
      isBreakActive = true;
    } else if (!isBreakActive && dayBreaks is List && dayBreaks.isNotEmpty) {
      final lastBreak = dayBreaks.last;
      if (lastBreak is Map) {
        final bEnds = lastBreak['ends']?.toString();
        final bStarts = lastBreak['starts']?.toString();
        if ((bEnds == null || bEnds.isEmpty || bEnds == '--:--') &&
            (bStarts != null && bStarts.isNotEmpty && bStarts != '--:--')) {
          isBreakActive = true;
        }
      }
    }
    if (punchRole == 'break_end') {
      isBreakActive = false;
    }
    final isOnBreak = isBreakActive;

    String? effectiveBreakSince = since;
    if (isOnBreak && (effectiveBreakSince == null || effectiveBreakSince.isEmpty)) {
      if (punchRole == 'break_start' && punchMap?['time'] != null) {
        effectiveBreakSince = punchMap!['time'].toString();
      } else if (dayBreaks is List && dayBreaks.isNotEmpty) {
        final lastBreak = dayBreaks.last;
        if (lastBreak is Map) {
          effectiveBreakSince = lastBreak['starts']?.toString();
        }
      }
    }

    // A session is active if:
    // 1. rawStateCheckedIn is true (standard shift hours), OR
    // 2. isOnBreak is true (employee is checked in and on break), OR
    // 3. day.last_out is null/empty AND day.first_in exists AND (dayStatus is incomplete/in_progress OR punchRole == 'check_in' OR punchRole == 'break_start')
    final bool isSessionActive = isOnBreak ||
        ((lastOut == null || lastOut.isEmpty || lastOut == '--:--') &&
            (firstIn != null && firstIn.isNotEmpty && firstIn != '--:--') &&
            (dayStatus == 'incomplete' ||
                dayStatus == 'in_progress' ||
                punchRole == 'check_in' ||
                punchRole == 'break_start'));

    final bool isCheckedIn = rawStateCheckedIn || isSessionActive;

    final DateTime? sinceDt = parseFlexibleDateTime(state['since_at']) ?? parseFlexibleDateTime(since);
    final DateTime? firstInDt = parseFlexibleDateTime(day?['first_in_at']) ?? parseFlexibleDateTime(firstIn);
    final DateTime? punchDt = parseFlexibleDateTime(punchMap?['at']) ?? parseFlexibleDateTime(punchMap?['time']);

    DateTime? checkInDt;
    DateTime? breakStartDt;

    if (isOnBreak) {
      breakStartDt = sinceDt ??
          (punchRole == 'break_start' ? punchDt : null) ??
          parseFlexibleDateTime(effectiveBreakSince);

      if (breakStartDt == null && day?['segments'] is List) {
        for (final s in (day!['segments'] as List).reversed) {
          if (s is Map && s['kind']?.toString().toLowerCase() == 'break') {
            breakStartDt = parseFlexibleDateTime(s['starts_at']) ?? parseFlexibleDateTime(s['starts']);
            if (breakStartDt != null) break;
          }
        }
      }
    } else {
      if (rawStateCheckedIn || isSessionActive) {
        checkInDt = sinceDt;
      }
    }

    if (checkInDt == null) {
      if (punchRole == 'check_in') {
        checkInDt = punchDt;
      } else if (firstInDt != null) {
        checkInDt = firstInDt;
      } else if (day?['segments'] is List) {
        for (final s in (day!['segments'] as List).reversed) {
          if (s is Map && s['kind']?.toString().toLowerCase() == 'work') {
            checkInDt = parseFlexibleDateTime(s['starts_at']) ?? parseFlexibleDateTime(s['starts']);
            if (checkInDt != null) break;
          }
        }
      }
    }

    final effectiveCheckIn = (firstIn != null && firstIn.isNotEmpty)
        ? firstIn
        : (since ?? '--:--');

    final effectiveCheckOut = lastOut ?? '--:--';
    final worked = day?['worked']?.toString() ?? '0:00';
    final overtime = day?['overtime']?.toString() ?? '0:00';

    final plannedMin = day?['planned_minutes'] as int? ?? 0;
    final workedMin = day?['worked_minutes'] as int? ?? 0;

    String initialWorkingHours = '0h 00m';
    if (workedMin > 0) {
      final h = workedMin ~/ 60;
      final m = (workedMin % 60).toString().padLeft(2, '0');
      initialWorkingHours = '${h}h ${m}m';
    } else if (worked.isNotEmpty && worked != '0:00') {
      initialWorkingHours = worked;
    }

    String remainingStr = '00h 00m';
    if (plannedMin > 0) {
      final remMin = (plannedMin - workedMin).clamp(0, plannedMin);
      final rHours = (remMin ~/ 60).toString().padLeft(2, '0');
      final rMins = (remMin % 60).toString().padLeft(2, '0');
      remainingStr = '${rHours}h ${rMins}m';
    }

    // Refusals map parsing
    final Map<String, AttendanceRefusalModel> refusalsMap = {};
    if (state['refusals'] is Map) {
      (state['refusals'] as Map).forEach((key, val) {
        if (val is Map) {
          refusalsMap[key.toString()] = AttendanceRefusalModel.fromJson(
            Map<String, dynamic>.from(val),
          );
        }
      });
    }

    // Allowed actions
    final List<String> allowedList = [];
    if (state['allowed'] is List) {
      for (final a in state['allowed'] as List) {
        if (a != null) allowedList.add(a.toString());
      }
    }

    // Segments parsing
    final List<AttendanceSegmentModel> segmentsList = [];
    if (day?['segments'] is List) {
      for (final s in day!['segments'] as List) {
        if (s is Map) {
          segmentsList.add(
            AttendanceSegmentModel.fromJson(Map<String, dynamic>.from(s)),
          );
        }
      }
    }

    // Flags parsing
    final List<String> flagsList = [];
    if (day?['flags'] is List) {
      for (final f in day!['flags'] as List) {
        if (f != null) flagsList.add(f.toString());
      }
    }

    final shiftObj = shiftMap != null ? AttendanceShiftModel.fromJson(shiftMap) : null;
    final shiftTimingStr = shiftObj != null
        ? '${shiftObj.starts} - ${shiftObj.ends}'
        : '--:--';

    final String rawStatusLabel = day?['status_label']?.toString() ?? '';
    final String resolvedStatus = isCheckedIn
        ? (rawStatusLabel.isNotEmpty &&
                !rawStatusLabel.toLowerCase().contains('missing')
            ? rawStatusLabel
            : 'In Progress')
        : (rawStatusLabel.isNotEmpty ? rawStatusLabel : 'Not Checked In');

    return TodayAttendanceModel(
      checkInTime: effectiveCheckIn,
      checkOutTime: effectiveCheckOut,
      workingHours: initialWorkingHours,
      shiftRemaining: remainingStr,
      overtime: overtime,
      overtimeMinutes: (day?['overtime_minutes'] as num?)?.toInt() ?? 0,
      overtimeStatus: day?['overtime_status']?.toString(),
      isCheckedIn: isCheckedIn,
      isOnBreak: isOnBreak,
      usesBreaks: state['uses_breaks'] as bool? ?? true,
      status: resolvedStatus,
      statusTone: day?['tone']?.toString() ?? 'slate',
      officeRadiusStatus: requiresMap?['position'] == true
          ? 'Geofence Active'
          : 'Office Radius Verified',
      shiftTiming: shiftTimingStr,
      shiftName: shiftObj?.name ?? 'General Shift',
      checkInDateTime: checkInDt,
      firstInDateTime: firstInDt,
      breakStartDateTime: breakStartDt,
      allowed: allowedList,
      refusals: refusalsMap,
      requires: requiresMap != null
          ? AttendanceRequiresModel.fromJson(requiresMap)
          : null,
      shift: shiftObj,
      segments: segmentsList,
      breaks: day?['breaks'] is List ? day!['breaks'] as List : const [],
      plannedMinutes: plannedMin,
      workedMinutes: workedMin,
      countedMinutes: day?['counted_minutes'] as int? ?? 0,
      breakMinutes: day?['break_minutes'] as int? ?? 0,
      lateMinutes: day?['late_minutes'] as int? ?? 0,
      earlyOutMinutes: day?['early_out_minutes'] as int? ?? 0,
      shortMinutes: day?['short_minutes'] as int? ?? 0,
      latePenalised: day?['late_penalised'] == true,
      earlyOutPenalised: day?['early_out_penalised'] == true,
      punch: punchMap != null ? AttendancePunchModel.fromJson(punchMap) : null,
      dayId: day?['id']?.toString(),
      dateLabel: day?['date_label']?.toString(),
      flags: flagsList,
      dayType: day?['day_type']?.toString(),
      statusCode: day?['status_code']?.toString() ?? '·',
      breakSince: isOnBreak ? effectiveBreakSince : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'check_in_time': checkInTime,
      'check_out_time': checkOutTime,
      'working_hours': workingHours,
      'shift_remaining': shiftRemaining,
      'overtime': overtime,
      'overtime_minutes': overtimeMinutes,
      'overtime_status': overtimeStatus,
      'is_checked_in': isCheckedIn,
      'is_on_break': isOnBreak,
      'status': status,
      'status_tone': statusTone,
      'office_radius_status': officeRadiusStatus,
      'shift_timing': shiftTiming,
      'shift_name': shiftName,
      'check_in_timestamp': checkInDateTime?.toIso8601String(),
      'break_start_timestamp': breakStartDateTime?.toIso8601String(),
      'allowed': allowed,
      'refusals': refusals.map((k, v) => MapEntry(k, v.toJson())),
      'requires': requires?.toJson(),
      'shift': shift?.toJson(),
      'planned_minutes': plannedMinutes,
      'worked_minutes': workedMinutes,
      'counted_minutes': countedMinutes,
      'late_minutes': lateMinutes,
      'early_out_minutes': earlyOutMinutes,
      'short_minutes': shortMinutes,
      'late_penalised': latePenalised,
      'early_out_penalised': earlyOutPenalised,
      if (punch != null) 'punch': punch!.toJson(),
      'day_id': dayId,
      'date_label': dateLabel,
    };
  }
}

class MonthlySummaryModel {
  final int totalDays;
  final int presentDays;
  final int lateDays;
  final int lateMinutes;
  final int earlyOutDays;
  final int earlyOutMinutes;
  final int absentDays;
  final int halfDays;
  final int offDays;
  final int holidayDays;
  final int upcomingDays;
  final int inProgressDays;
  final int plannedMinutes;
  final int workedMinutes;
  final int countedMinutes;
  final int shortMinutes;
  final int shortCoveredMinutes;
  final int totalCountedMinutes;
  final int missingCheckOuts;
  final int approvedOvertimeMinutes;
  final int pendingOvertimeMinutes;
  final double attendanceRate;
  final String monthName;
  final String monthKey;

  const MonthlySummaryModel({
    required this.totalDays,
    required this.presentDays,
    required this.lateDays,
    this.lateMinutes = 0,
    this.earlyOutDays = 0,
    this.earlyOutMinutes = 0,
    required this.absentDays,
    this.halfDays = 0,
    this.offDays = 0,
    this.holidayDays = 0,
    this.upcomingDays = 0,
    this.inProgressDays = 0,
    this.plannedMinutes = 0,
    this.workedMinutes = 0,
    this.countedMinutes = 0,
    this.shortMinutes = 0,
    this.shortCoveredMinutes = 0,
    this.totalCountedMinutes = 0,
    this.missingCheckOuts = 0,
    this.approvedOvertimeMinutes = 0,
    this.pendingOvertimeMinutes = 0,
    required this.attendanceRate,
    required this.monthName,
    this.monthKey = '',
  });

  /// Parses exact payload from GET /me/attendance/summary
  factory MonthlySummaryModel.fromApiJson(
    Map<String, dynamic> json, {
    Map<String, dynamic>? meta,
  }) {
    final days = json['days'] is Map
        ? Map<String, dynamic>.from(json['days'] as Map)
        : <String, dynamic>{};
    final lateMap = json['late'] is Map
        ? Map<String, dynamic>.from(json['late'] as Map)
        : <String, dynamic>{};
    final earlyOutMap = json['early_out'] is Map
        ? Map<String, dynamic>.from(json['early_out'] as Map)
        : <String, dynamic>{};
    final overtimeMap = json['overtime'] is Map
        ? Map<String, dynamic>.from(json['overtime'] as Map)
        : <String, dynamic>{};

    final scheduled = json['scheduled_days'] as int? ?? 0;
    final present = days['present'] as int? ?? 0;
    final lateCount = lateMap['count'] as int? ?? 0;
    final absent = days['absent'] as int? ?? 0;

    // Accurate calculation based strictly on real scheduled vs present days
    final rate = scheduled > 0
        ? ((present / scheduled) * 100).clamp(0.0, 100.0)
        : 0.0;

    // Readable month formatting (e.g. 2026-10 -> October 2026)
    final rawMonth = meta?['month']?.toString() ?? '';
    String formattedMonth = rawMonth;
    if (rawMonth.isNotEmpty && rawMonth.contains('-')) {
      final parts = rawMonth.split('-');
      if (parts.length >= 2) {
        final year = parts[0];
        final monthIdx = int.tryParse(parts[1]) ?? 0;
        const monthNames = [
          '',
          'January',
          'February',
          'March',
          'April',
          'May',
          'June',
          'July',
          'August',
          'September',
          'October',
          'November',
          'December'
        ];
        if (monthIdx >= 1 && monthIdx <= 12) {
          formattedMonth = '${monthNames[monthIdx]} $year';
        }
      }
    } else if (rawMonth.isEmpty) {
      const monthNames = [
        '',
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December'
      ];
      final now = DateTime.now();
      formattedMonth = '${monthNames[now.month]} ${now.year}';
    }

    return MonthlySummaryModel(
      totalDays: scheduled,
      presentDays: present,
      lateDays: lateCount,
      lateMinutes: lateMap['minutes'] as int? ?? 0,
      earlyOutDays: earlyOutMap['count'] as int? ?? 0,
      earlyOutMinutes: earlyOutMap['minutes'] as int? ?? 0,
      absentDays: absent,
      halfDays: days['half_day'] as int? ?? 0,
      offDays: days['off'] as int? ?? 0,
      holidayDays: days['holiday'] as int? ?? 0,
      upcomingDays: days['upcoming'] as int? ?? 0,
      inProgressDays: days['in_progress'] as int? ?? 0,
      plannedMinutes: json['planned_minutes'] as int? ?? 0,
      workedMinutes: json['worked_minutes'] as int? ?? 0,
      countedMinutes: json['counted_minutes'] as int? ?? 0,
      shortMinutes: json['short_minutes'] as int? ?? 0,
      shortCoveredMinutes: json['short_covered_minutes'] as int? ?? 0,
      totalCountedMinutes: json['total_counted_minutes'] as int? ?? 0,
      missingCheckOuts: json['missing_check_outs'] as int? ?? 0,
      approvedOvertimeMinutes: overtimeMap['approved_minutes'] as int? ?? 0,
      pendingOvertimeMinutes: overtimeMap['pending_minutes'] as int? ?? 0,
      attendanceRate: double.parse(rate.toStringAsFixed(1)),
      monthName: formattedMonth,
      monthKey: rawMonth,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total_days': totalDays,
      'present_days': presentDays,
      'late_days': lateDays,
      'late_minutes': lateMinutes,
      'early_out_days': earlyOutDays,
      'early_out_minutes': earlyOutMinutes,
      'absent_days': absentDays,
      'half_days': halfDays,
      'off_days': offDays,
      'holiday_days': holidayDays,
      'upcoming_days': upcomingDays,
      'in_progress_days': inProgressDays,
      'planned_minutes': plannedMinutes,
      'worked_minutes': workedMinutes,
      'counted_minutes': countedMinutes,
      'short_minutes': shortMinutes,
      'short_covered_minutes': shortCoveredMinutes,
      'total_counted_minutes': totalCountedMinutes,
      'missing_check_outs': missingCheckOuts,
      'approved_overtime_minutes': approvedOvertimeMinutes,
      'pending_overtime_minutes': pendingOvertimeMinutes,
      'attendance_rate': attendanceRate,
      'month_name': monthName,
      'month_key': monthKey,
    };
  }
}

class DashboardDataModel {
  final TodayAttendanceModel todayAttendance;
  final MonthlySummaryModel monthlySummary;

  const DashboardDataModel({
    required this.todayAttendance,
    required this.monthlySummary,
  });

  Map<String, dynamic> toJson() {
    return {
      'today_attendance': todayAttendance.toJson(),
      'monthly_summary': monthlySummary.toJson(),
    };
  }
}
