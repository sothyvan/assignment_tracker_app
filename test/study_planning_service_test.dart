import 'package:assignment_tracker_app/model/assignment.dart';
import 'package:assignment_tracker_app/model/assignment_status.dart';
import 'package:assignment_tracker_app/model/availability_block.dart';
import 'package:assignment_tracker_app/model/study_session.dart';
import 'package:assignment_tracker_app/model/subject.dart';
import 'package:assignment_tracker_app/service/study_planning_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final planner = StudyPlanningService();
  DateTime monday(int hour, [int minute = 0]) =>
      DateTime(2030, 1, 7, hour, minute);
  AvailabilityBlock block(int start, int end) => AvailabilityBlock(
    id: start,
    dayOfWeek: Weekday.monday,
    startTime: Duration(hours: start),
    endTime: Duration(hours: end),
  );
  Assignment assignment(int id) => Assignment(
    id: id,
    title: 'Assignment $id',
    subject: Subject(id: 1, name: 'History'),
    deadline: monday(12),
    estimatedEffort: 2,
  );
  late Assignment essay;
  setUp(() => essay = assignment(1));
  StudySession session(DateTime start, DateTime end, [Assignment? owner]) =>
      StudySession(
        id: start.millisecondsSinceEpoch,
        assignment: owner ?? essay,
        startDateTime: start,
        endDateTime: end,
      );
  String? validate(
    StudySession booking, {
    List<StudySession> saved = const [],
  }) => planner.validateBooking(
    newSession: booking,
    availabilityBlocks: [block(9, 12)],
    existingSessions: saved,
    now: monday(8),
  );

  test('the last minute of a day is bookable only with midnight coverage', () {
    final midnight = DateTime(2030, 1, 8);
    essay.deadline = midnight;
    final booking = session(monday(23, 59), midnight);
    final blocks = [block(23, 24)];
    final capacity = planner.calculateCapacity(
      assignment: essay,
      availabilityBlocks: blocks,
      existingSessions: [],
      now: monday(23, 59),
    );
    expect(capacity.freeMinutes, 1);
    expect(
      planner.validateBooking(
        newSession: booking,
        availabilityBlocks: blocks,
        existingSessions: [],
        now: monday(23),
      ),
      isNull,
    );
    expect(
      planner.validateBooking(
        newSession: booking,
        availabilityBlocks: [block(22, 23)],
        existingSessions: [],
        now: monday(22),
      ),
      contains('outside'),
    );
    expect(
      planner.availabilityConflict(blocks, [], [booking], now: monday(23)),
      isNotNull,
    );
  });

  test('availability protects ongoing sessions until their end time', () {
    final blocks = [block(9, 11)];
    final bookings = [session(monday(9), monday(10))];
    expect(
      planner.availabilityConflict(blocks, [], bookings, now: monday(9, 59)),
      isNotNull,
    );
    expect(
      planner.availabilityConflict(blocks, [], bookings, now: monday(10)),
      isNull,
    );
    expect(
      planner.availabilityConflict([], blocks, bookings, now: monday(8)),
      isNull,
    );
  });

  test('recurring capacity clips partial minutes, the deadline, and other assignments', () {
    essay.deadline = DateTime(2030, 1, 14, 9, 30, 45);
    final result = planner.calculateCapacity(
      assignment: essay,
      availabilityBlocks: [block(9, 12)],
      now: monday(9).add(const Duration(seconds: 5)),
      existingSessions: [
        session(monday(11), monday(12), assignment(2)),
        session(monday(10), monday(10, 30)),
      ],
    );
    expect(result.remainingMinutes, 90);
    expect(result.freeMinutes, 119);
    expect(result.windows, hasLength(3));
    expect(result.windows[0].start, monday(9, 1));
    expect(result.windows[0].end, monday(10));
    expect(result.windows[1].start, monday(10, 30));
    expect(result.windows[1].end, monday(11));
    expect(result.windows[2].start, DateTime(2030, 1, 14, 9));
    expect(result.windows[2].end, DateTime(2030, 1, 14, 9, 30));
  });

  test('two bookings leave one free hour and a one-hour shortfall', () {
    essay.estimatedEffort = 3;
    final capacity = planner.calculateCapacity(
      assignment: essay,
      availabilityBlocks: [block(9, 12)],
      existingSessions: [
        session(monday(10), monday(11), assignment(2)),
        session(monday(9), monday(10)),
      ],
      now: monday(8),
    );
    expect(capacity.remainingMinutes, 120);
    expect(capacity.freeMinutes, 60);
    expect(capacity.windows.single.start, monday(11));
    expect(capacity.windows.single.end, monday(12));
  });

  test('back-to-back blocks provide continuous time, a gap splits it', () {
    final booking = session(monday(9, 30), monday(11, 30));
    for (final adjacent in [true, false]) {
      final blocks = [block(11, 12), block(9, adjacent ? 11 : 10)];
      final capacity = planner.calculateCapacity(
        assignment: essay,
        availabilityBlocks: blocks,
        existingSessions: [],
        now: monday(8),
      );
      expect(capacity.windows.length, adjacent ? 1 : 2);
      expect(
        planner.validateBooking(
          newSession: booking,
          availabilityBlocks: blocks,
          existingSessions: [],
          now: monday(8),
        ),
        adjacent ? isNull : contains('outside'),
      );
    }
  });

  test(
    'rejects out-of-range times and enforces overlap and remaining effort',
    () {
      final other = session(monday(9), monday(10), assignment(2));
      expect(validate(session(monday(10), monday(12)), saved: [other]), isNull);
      expect(
        validate(session(monday(9, 59), monday(10, 30)), saved: [other]),
        contains('overlaps'),
      );
      expect(
        validate(
          session(monday(10), monday(12)),
          saved: [session(monday(9), monday(10))],
        ),
        contains('exceed'),
      );
      expect(validate(session(monday(8), monday(10))), contains('outside'));
      expect(
        validate(session(monday(11), monday(12, 1))),
        contains('deadline'),
      );
      expect(validate(session(monday(7), monday(9))), contains('past'));
      expect(validate(session(monday(10), monday(10))), contains('before end'));
      expect(
        validate(session(monday(11), DateTime(2030, 1, 8, 9))),
        contains('same day'),
      );
    },
  );

  test('completed assignments and missing effort cannot be booked', () {
    final booking = session(monday(9), monday(10));
    essay.status = AssignmentStatus.completed;
    expect(validate(booking), contains('completed'));
    essay.status = AssignmentStatus.pending;
    essay.estimatedEffort = null;
    expect(validate(booking), contains('estimated effort'));
    expect(
      () => planner.calculateCapacity(
        assignment: essay,
        availabilityBlocks: [],
        existingSessions: [],
        now: monday(8),
      ),
      throwsFormatException,
    );
  });
}
