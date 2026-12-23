import 'dart:math' as math;

import '../model/assignment.dart';
import '../model/assignment_status.dart';
import '../model/availability_block.dart';
import '../model/study_session.dart';

// A free slot on a specific date, such as Monday 7 January, 9 to 10.
class StudyWindow {
  final DateTime start;
  final DateTime end;

  StudyWindow(this.start, this.end);
}

// Weekly availability repeats, so only the clock times matter here.
class _ClockRange {
  final Duration start;
  Duration end;

  _ClockRange(this.start, this.end);
}

class StudyCapacity {
  StudyCapacity(this.remainingMinutes, this.windows);

  final int remainingMinutes;
  final List<StudyWindow> windows;

  int get freeMinutes {
    int total = 0;
    for (final window in windows) {
      total += window.end.difference(window.start).inMinutes;
    }
    return total;
  }
}

class StudyPlanningService {
  static const _missingEffort =
      'Please enter the estimated effort before booking.';

  // Adjacent blocks remain separately editable, but form one booking window.
  Map<Weekday, List<_ClockRange>> _weeklyRanges(
    List<AvailabilityBlock> blocks,
  ) {
    final schedule = <Weekday, List<_ClockRange>>{};
    for (final day in Weekday.values) {
      schedule[day] = [];
    }
    final sorted = blocks.toList();
    sorted.sort((a, b) => a.startTime.compareTo(b.startTime));

    for (final block in sorted) {
      final ranges = schedule[block.dayOfWeek]!;
      if (ranges.isNotEmpty && ranges.last.end == block.startTime) {
        ranges.last.end = block.endTime;
      } else {
        ranges.add(_ClockRange(block.startTime, block.endTime));
      }
    }
    return schedule;
  }

  int _remainingMinutes(Assignment assignment, List<StudySession> sessions) {
    final estimate = assignment.estimatedEffort;
    if (estimate == null || estimate <= 0) {
      throw const FormatException(_missingEffort);
    }
    int booked = 0;
    for (final session in sessions) {
      if (session.assignment.id == assignment.id) {
        booked += session.durationMinutes;
      }
    }
    return math.max(0, assignment.estimatedMinutes! - booked);
  }

  StudyCapacity calculateCapacity({
    required Assignment assignment,
    required List<AvailabilityBlock> availabilityBlocks,
    required List<StudySession> existingSessions,
    DateTime? now,
  }) {
    final remaining = _remainingMinutes(assignment, existingSessions);
    final current = now ?? DateTime.now();
    // The time wheel can only book whole minutes.
    final minute = current.copyWith(second: 0, millisecond: 0, microsecond: 0);
    final earliest = minute.isBefore(current)
        ? minute.add(const Duration(minutes: 1))
        : minute;
    final deadline = assignment.deadline.copyWith(
      second: 0,
      millisecond: 0,
      microsecond: 0,
    );
    final windows = <StudyWindow>[];
    if (assignment.status == AssignmentStatus.completed ||
        !earliest.isBefore(deadline)) {
      return StudyCapacity(remaining, windows);
    }

    final booked = existingSessions.toList();
    booked.sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
    final schedule = _weeklyRanges(availabilityBlocks);

    var day = DateTime(earliest.year, earliest.month, earliest.day);
    int nextBooking = 0;
    while (day.isBefore(deadline)) {
      final weekday = Weekday.values[day.weekday - 1];
      for (final range in schedule[weekday]!) {
        var start = _timeOnDay(day, range.start);
        var end = _timeOnDay(day, range.end);
        if (start.isBefore(earliest)) start = earliest;
        if (end.isAfter(deadline)) end = deadline;
        if (!start.isBefore(end)) continue;

        // Both lists are in time order. Skip bookings that already ended.
        while (nextBooking < booked.length &&
            !booked[nextBooking].endDateTime.isAfter(start)) {
          nextBooking++;
        }
        for (int i = nextBooking; i < booked.length; i++) {
          final session = booked[i];
          if (!session.startDateTime.isBefore(end)) break;
          if (session.startDateTime.isAfter(start)) {
            windows.add(StudyWindow(start, session.startDateTime));
          }
          if (session.endDateTime.isAfter(start)) {
            start = session.endDateTime;
          }
          if (!start.isBefore(end)) break;
        }
        if (start.isBefore(end)) {
          windows.add(StudyWindow(start, end));
        }
      }
      day = DateTime(day.year, day.month, day.day + 1);
    }
    return StudyCapacity(remaining, windows);
  }

  DateTime _timeOnDay(DateTime day, Duration time) {
    return DateTime(
      day.year,
      day.month,
      day.day,
      time.inHours,
      time.inMinutes % 60,
    );
  }

  String? validateBooking({
    required StudySession newSession,
    required List<AvailabilityBlock> availabilityBlocks,
    required List<StudySession> existingSessions,
    DateTime? now,
  }) {
    final assignment = newSession.assignment;
    final start = newSession.startDateTime;
    final end = newSession.endDateTime;

    if (assignment.status == AssignmentStatus.completed) {
      return 'Cannot book a study session for a completed assignment.';
    }
    if ((assignment.estimatedEffort ?? 0) <= 0) {
      return _missingEffort;
    }
    if (!start.isBefore(end) || newSession.durationMinutes < 1) {
      return 'Start time must be before end time.';
    }
    if (start.isBefore(now ?? DateTime.now())) {
      return 'Cannot book a study session in the past.';
    }
    if (start.year != end.year ||
        start.month != end.month ||
        start.day != end.day) {
      return 'Study sessions must start and end on the same day.';
    }
    if (end.isAfter(assignment.deadline)) {
      return 'This session ends after the assignment deadline.';
    }

    final sessionStart = Duration(hours: start.hour, minutes: start.minute);
    final sessionEnd = Duration(hours: end.hour, minutes: end.minute);
    final weekday = Weekday.values[start.weekday - 1];
    final schedule = _weeklyRanges(availabilityBlocks);
    bool fitsAvailability = false;
    for (final range in schedule[weekday]!) {
      if (sessionStart >= range.start && sessionEnd <= range.end) {
        fitsAvailability = true;
        break;
      }
    }
    if (!fitsAvailability) {
      return 'This session is outside your availability.';
    }
    for (final session in existingSessions) {
      if (start.isBefore(session.endDateTime) &&
          end.isAfter(session.startDateTime)) {
        return 'Session overlaps with another booked session.';
      }
    }
    if (newSession.durationMinutes >
        _remainingMinutes(assignment, existingSessions)) {
      return 'This session would exceed the assignment estimated effort.';
    }
    return null;
  }
}
