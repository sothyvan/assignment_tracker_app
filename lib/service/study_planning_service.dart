import 'dart:math' as math;

import '../model/assignment.dart';
import '../model/assignment_status.dart';
import '../model/availability_block.dart';
import '../model/study_session.dart';

typedef StudyWindow = ({DateTime start, DateTime end});
typedef _ClockRange = ({Duration start, Duration end});

class StudyCapacity {
  StudyCapacity(this.remainingMinutes, this.windows);

  final int remainingMinutes;
  final List<StudyWindow> windows;

  late final int freeMinutes = windows.fold<int>(
    0,
    (total, window) => total + window.end.difference(window.start).inMinutes,
  );
}

class StudyplanningService {
  // Adjacent blocks remain separately editable, but form one booking window.
  Map<Weekday, List<_ClockRange>> _weeklyRanges(
    List<AvailabilityBlock> blocks,
  ) {
    final schedule = <Weekday, List<_ClockRange>>{};
    final sorted = [...blocks]
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
    for (final block in sorted) {
      final ranges = schedule.putIfAbsent(block.dayOfWeek, () => []);
      if (ranges.isNotEmpty && ranges.last.end == block.startTime) {
        ranges.last = (start: ranges.last.start, end: block.endTime);
      } else {
        ranges.add((start: block.startTime, end: block.endTime));
      }
    }
    return schedule;
  }

  int _remainingMinutes(Assignment assignment, List<StudySession> sessions) {
    final estimate = assignment.estimatedEffort;
    if (estimate == null || estimate <= 0) {
      throw const FormatException(
        'Please enter the estimated effort before booking.',
      );
    }
    final booked = sessions
        .where((s) => s.assignment.id == assignment.id)
        .fold<int>(0, (total, s) => total + s.durationMinutes);
    return math.max(0, (estimate * 60).round() - booked);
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

    final booked = [...existingSessions]
      ..sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
    final schedule = _weeklyRanges(availabilityBlocks);
    var nextBooking = 0;
    for (
      var day = DateTime(earliest.year, earliest.month, earliest.day);
      day.isBefore(deadline);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      DateTime at(Duration time) => DateTime(
        day.year,
        day.month,
        day.day,
        time.inHours,
        time.inMinutes.remainder(60),
      );
      for (final range
          in schedule[Weekday.values[day.weekday - 1]] ??
              const <_ClockRange>[]) {
        var start = at(range.start);
        var end = at(range.end);
        if (start.isBefore(earliest)) start = earliest;
        if (end.isAfter(deadline)) end = deadline;
        if (!start.isBefore(end)) continue;

        // Subtract only the part of each booking inside this availability block.
        while (nextBooking < booked.length &&
            !booked[nextBooking].endDateTime.isAfter(start)) {
          nextBooking++;
        }
        for (var i = nextBooking; i < booked.length; i++) {
          final session = booked[i];
          if (!session.startDateTime.isBefore(end)) break;
          if (session.startDateTime.isAfter(start)) {
            windows.add((start: start, end: session.startDateTime));
          }
          if (session.endDateTime.isAfter(start)) start = session.endDateTime;
          if (!start.isBefore(end)) break;
        }
        if (start.isBefore(end)) windows.add((start: start, end: end));
      }
    }
    return StudyCapacity(remaining, windows);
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
    if (assignment.estimatedEffort == null ||
        assignment.estimatedEffort! <= 0) {
      return 'Please enter the estimated effort before booking.';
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
    final ranges = _weeklyRanges(
      availabilityBlocks,
    )[Weekday.values[start.weekday - 1]];
    final fitsAvailability =
        ranges?.any(
          (range) => sessionStart >= range.start && sessionEnd <= range.end,
        ) ??
        false;
    if (!fitsAvailability) {
      return 'This session is outside your availability.';
    }
    if (existingSessions.any(
      (session) =>
          start.isBefore(session.endDateTime) &&
          end.isAfter(session.startDateTime),
    )) {
      return 'Session overlaps with another booked session.';
    }
    if (newSession.durationMinutes >
        _remainingMinutes(assignment, existingSessions)) {
      return 'This session would exceed the assignment estimated effort.';
    }
    return null;
  }
}
