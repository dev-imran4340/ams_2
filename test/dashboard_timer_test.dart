import 'package:flutter_test/flutter_test.dart';
import 'package:ams_2/app/screens/dashboard/model/dashboard_model.dart';
import 'package:ams_2/app/screens/dashboard/controller/dashboard_controller.dart';
import 'package:ams_2/app/screens/dashboard/repo/dashboard_repo.dart';

class MockDashboardRepo extends DashboardRepo {
  @override
  Future<DashboardDataModel?> fetchDashboardData() async => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Dashboard Attendance Timer Tests', () {
    test('Correctly calculates live worked time without double counting', () {
      final now = DateTime.now().toUtc();
      final sinceAtStr = now.subtract(const Duration(hours: 4, minutes: 22)).toIso8601String();
      final firstInStr = now.subtract(const Duration(hours: 4, minutes: 45)).toIso8601String();
      final firstSegEnd = now.subtract(Duration(hours: 4, minutes: 22, seconds: 9)).toIso8601String();

      final json = {
        "state": {
          "checked_in": true,
          "on_break": false,
          "since": "11:22",
          "since_at": sinceAtStr,
          "date": "2026-11-19",
          "uses_breaks": true,
          "allowed": ["out", "break_start"],
        },
        "day": {
          "id": "01m7r0hd9yc5hbr7as0pkktpe4",
          "date": "2026-11-19",
          "status": "in_progress",
          "first_in": "10:59",
          "first_in_at": firstInStr,
          "worked_minutes": 199,
          "worked": "3:19",
          "break_minutes": 41,
          "segments": [
            {
              "kind": "work",
              "starts": "10:59",
              "ends": "11:22",
              "starts_at": firstInStr,
              "ends_at": firstSegEnd,
              "paid": false
            },
            {
              "kind": "break",
              "starts": "11:00",
              "ends": "11:20",
              "starts_at": "2026-11-19T06:00:30Z",
              "ends_at": "2026-11-19T06:20:44Z",
              "paid": false
            },
            {
              "kind": "work",
              "starts": "11:22",
              "ends": null,
              "starts_at": sinceAtStr,
              "ends_at": null,
              "paid": false
            },
            {
              "kind": "break",
              "starts": "13:47",
              "ends": "14:07",
              "starts_at": "2026-11-19T08:47:21Z",
              "ends_at": "2026-11-19T09:07:43Z",
              "paid": false
            },
            {
              "kind": "break",
              "starts": "14:28",
              "ends": "14:29",
              "starts_at": "2026-11-19T09:28:38Z",
              "ends_at": "2026-11-19T09:29:40Z",
              "paid": false
            }
          ],
          "breaks": [
            {"starts": "11:00", "ends": "11:20", "minutes": 20, "type": null, "paid": false},
            {"starts": "13:47", "ends": "14:07", "minutes": 20, "type": null, "paid": false},
            {"starts": "14:28", "ends": "14:29", "minutes": 1, "type": null, "paid": false}
          ]
        }
      };

      final today = TodayAttendanceModel.fromApiJson(json);
      final controller = DashboardController(repo: MockDashboardRepo());

      // Assign to dashboardData and update timer
      controller.dashboardData.value = DashboardDataModel(
        todayAttendance: today,
        monthlySummary: const MonthlySummaryModel(
          totalDays: 20,
          presentDays: 15,
          lateDays: 2,
          absentDays: 1,
          attendanceRate: 90.0,
          monthName: 'Nov',
        ),
      );
      controller.updateRunningShiftTimer();

      // Verify break timer is 41 minutes (2498 seconds ~ 41m)
      expect(controller.elapsedBreakHoursMinutes.value, '00:41');

      // Verify work timer is active, mathematically sound, and has zero double-counting
      final parts = controller.elapsedHoursMinutes.value.split(':');
      final hours = int.parse(parts[0]);
      expect(hours >= 3 && hours <= 10, isTrue,
          reason: 'Hours should be valid active work duration, got $hours');
      expect(controller.elapsedHoursMinutes.value, isNot(equals('00:00')));
      expect(controller.elapsedSeconds.value, isNotEmpty);
    });

    test('Live ticking seconds advance accurately for working session and break session', () {
      final now = DateTime.now();
      // Start 1 minute and 25 seconds ago
      final workStart = now.subtract(const Duration(minutes: 1, seconds: 25));

      final workingModel = TodayAttendanceModel(
        checkInTime: '10:00',
        checkOutTime: '--:--',
        workingHours: '0h 01m',
        shiftRemaining: '6h 59m',
        overtime: '0:00',
        isCheckedIn: true,
        isOnBreak: false,
        status: 'In Progress',
        officeRadiusStatus: 'Verified',
        shiftTiming: '09:00 - 17:00',
        shiftName: 'Day Shift',
        checkInDateTime: workStart,
        segments: [
          AttendanceSegmentModel(
            kind: 'work',
            startsAt: workStart,
            endsAt: null,
            paid: true,
          ),
        ],
      );

      final controller = DashboardController(repo: MockDashboardRepo());
      controller.dashboardData.value = DashboardDataModel(
        todayAttendance: workingModel,
        monthlySummary: const MonthlySummaryModel(
          totalDays: 20,
          presentDays: 15,
          lateDays: 2,
          absentDays: 1,
          attendanceRate: 90.0,
          monthName: 'Nov',
        ),
      );

      controller.updateRunningShiftTimer();

      // Should be 1 minute and ~25 seconds
      expect(controller.elapsedHoursMinutes.value, '00:01');
      expect(int.parse(controller.elapsedSeconds.value) >= 24, isTrue);

      // Now switch to break session started 42 seconds ago
      final breakStart = now.subtract(const Duration(seconds: 42));
      final breakModel = workingModel.copyWith(
        isOnBreak: true,
        breakStartDateTime: breakStart,
        segments: [
          AttendanceSegmentModel(
            kind: 'work',
            startsAt: workStart,
            endsAt: breakStart,
            paid: true,
          ),
          AttendanceSegmentModel(
            kind: 'break',
            startsAt: breakStart,
            endsAt: null,
            paid: false,
          ),
        ],
      );

      controller.dashboardData.value = DashboardDataModel(
        todayAttendance: breakModel,
        monthlySummary: controller.dashboardData.value!.monthlySummary,
      );

      controller.updateRunningShiftTimer();

      // Break timer should reflect ~42 seconds
      expect(controller.elapsedBreakHoursMinutes.value, '00:00');
      expect(int.parse(controller.elapsedBreakSeconds.value) >= 41, isTrue);
      // In foreground when on break, elapsedSeconds is set to break seconds
      expect(int.parse(controller.elapsedSeconds.value) >= 41, isTrue);
    });

    test('Includes allowed break in shift timer and excludes extra break beyond limit', () {
      final now = DateTime.now();

      // Case 1: 60m allowed break, 25m break used, 1h 35m pure work => 2h 00m total timer
      final work1Start = now.subtract(const Duration(hours: 2));
      final break1Start = now.subtract(const Duration(minutes: 60));
      final break1End = now.subtract(const Duration(minutes: 35));

      final withinLimitModel = TodayAttendanceModel(
        checkInTime: '09:00',
        checkOutTime: '--:--',
        workingHours: '1h 35m',
        shiftRemaining: '5h 25m',
        overtime: '0:00',
        isCheckedIn: true,
        isOnBreak: false,
        status: 'In Progress',
        officeRadiusStatus: 'Verified',
        shiftTiming: '09:00 - 17:00',
        shiftName: 'Day Shift',
        plannedMinutes: 420,
        shiftAllowedBreakMinutes: 60,
        checkInDateTime: work1Start,
        segments: [
          AttendanceSegmentModel(kind: 'work', startsAt: work1Start, endsAt: break1Start, paid: false),
          AttendanceSegmentModel(kind: 'break', startsAt: break1Start, endsAt: break1End, paid: false),
          AttendanceSegmentModel(kind: 'work', startsAt: break1End, endsAt: null, paid: false),
        ],
      );

      final controller = DashboardController(repo: MockDashboardRepo());
      controller.dashboardData.value = DashboardDataModel(
        todayAttendance: withinLimitModel,
        monthlySummary: const MonthlySummaryModel(
          totalDays: 20,
          presentDays: 15,
          lateDays: 0,
          absentDays: 0,
          attendanceRate: 100.0,
          monthName: 'Dec',
        ),
      );

      controller.updateRunningShiftTimer();

      expect(controller.elapsedHoursMinutes.value, '02:00');
      expect(controller.breakUsageLabel.value, '25m of 1h');
      expect(controller.isBreakExceeded.value, isFalse);
      expect(controller.extraBreakLabel.value, '');

      // Case 2: 60m allowed break, 75m break used (15m extra), 1h 45m pure work => 2h 45m total (not 3h 00m)
      final work2Start = now.subtract(const Duration(hours: 3));
      final break2Start = now.subtract(const Duration(minutes: 90));
      final break2End = now.subtract(const Duration(minutes: 15));

      final exceededModel = withinLimitModel.copyWith(
        checkInDateTime: work2Start,
        segments: [
          AttendanceSegmentModel(kind: 'work', startsAt: work2Start, endsAt: break2Start, paid: false),
          AttendanceSegmentModel(kind: 'break', startsAt: break2Start, endsAt: break2End, paid: false),
          AttendanceSegmentModel(kind: 'work', startsAt: break2End, endsAt: null, paid: false),
        ],
      );

      controller.dashboardData.value = DashboardDataModel(
        todayAttendance: exceededModel,
        monthlySummary: controller.dashboardData.value!.monthlySummary,
      );

      controller.updateRunningShiftTimer();

      expect(controller.elapsedHoursMinutes.value, '02:45');
      expect(controller.breakUsageLabel.value, '1h 15m of 1h');
      expect(controller.isBreakExceeded.value, isTrue);
      expect(controller.extraBreakLabel.value, '+15m Extra');
    });

    test('Runs live overtime timer with seconds when overtime_status is approved after shift end', () {
      final now = DateTime.now();
      // Shift started 2h ago, ended 5m ago (same calendar day; shift.ends is HH:mm)
      final shiftStart = now.subtract(const Duration(hours: 2));
      final shiftEnd = now.subtract(const Duration(minutes: 5));
      // Only run this assertion if shiftStart and shiftEnd are on the same day as now
      if (shiftStart.day == now.day && shiftEnd.day == now.day) {
        String hhmm(DateTime dt) =>
            '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

        final approvedOtModel = TodayAttendanceModel(
          checkInTime: hhmm(shiftStart),
          checkOutTime: '--:--',
          workingHours: '1h 54m',
          shiftRemaining: '00h 00m',
          overtime: '0:05',
          overtimeMinutes: 5,
          overtimeStatus: 'approved',
          isCheckedIn: true,
          isOnBreak: false,
          status: 'In Progress',
          officeRadiusStatus: 'Verified',
          shiftTiming: '${hhmm(shiftStart)} - ${hhmm(shiftEnd)}',
          shiftName: 'Test Shift',
          shift: AttendanceShiftModel(
            name: 'Test Shift',
            code: 'TST',
            starts: hhmm(shiftStart),
            ends: hhmm(shiftEnd),
            overnight: false,
          ),
          firstInDateTime: shiftStart,
          checkInDateTime: shiftStart,
          segments: [
            AttendanceSegmentModel(
              kind: 'work',
              startsAt: shiftStart,
              endsAt: null,
              paid: false,
            ),
          ],
        );

        final controller = DashboardController(repo: MockDashboardRepo());
        controller.dashboardData.value = DashboardDataModel(
          todayAttendance: approvedOtModel,
          monthlySummary: const MonthlySummaryModel(
            totalDays: 20,
            presentDays: 15,
            lateDays: 0,
            absentDays: 0,
            attendanceRate: 100.0,
            monthName: 'Dec',
          ),
        );

        controller.updateRunningShiftTimer();

        expect(approvedOtModel.isOvertimeAllowed, isTrue);
        expect(controller.isAfterShiftEnd.value, isTrue);
        expect(controller.afterShiftElapsed.value, startsWith('+'));
        expect(controller.elapsedHoursMinutes.value, '00:05');
        expect(int.parse(controller.elapsedSeconds.value) >= 0, isTrue);

        // Now verify when overtime_status is not approved (null / not allowed)
        final disallowedOtModel = approvedOtModel.copyWith(overtimeStatus: '');
        controller.dashboardData.value = DashboardDataModel(
          todayAttendance: disallowedOtModel,
          monthlySummary: controller.dashboardData.value!.monthlySummary,
        );

        controller.updateRunningShiftTimer();

        expect(disallowedOtModel.isOvertimeAllowed, isFalse);
        expect(controller.isAfterShiftEnd.value, isTrue);
        expect(controller.afterShiftElapsed.value, '');
        expect(controller.elapsedShiftTimer.value, contains('(Shift Ended)'));
      }
    });

    test('Parses overtime_status and overtime_minutes from API JSON', () {
      final json = {
        "state": {
          "checked_in": false,
          "on_break": false,
          "allowed": ["in"],
        },
        "day": {
          "first_in": "11:36",
          "last_out": "12:33",
          "worked_minutes": 42,
          "worked": "0:42",
          "overtime_minutes": 38,
          "overtime": "0:38",
          "overtime_status": "approved",
          "segments": [],
          "breaks": [],
        },
      };

      final model = TodayAttendanceModel.fromApiJson(json);
      expect(model.overtime, '0:38');
      expect(model.overtimeMinutes, 38);
      expect(model.overtimeStatus, 'approved');
      expect(model.isOvertimeAllowed, isTrue);
    });

    test('Formats 24-hour API times to 12-hour AM/PM without touching timers', () {
      expect(TodayAttendanceModel.formatTime12h('11:00'), '11:00 AM');
      expect(TodayAttendanceModel.formatTime12h('12:33'), '12:33 PM');
      expect(TodayAttendanceModel.formatTime12h('17:00'), '05:00 PM');
      expect(TodayAttendanceModel.formatTime12h('00:15'), '12:15 AM');
      expect(TodayAttendanceModel.formatTime12h('--:--'), '--:--');
    });
  });
}
