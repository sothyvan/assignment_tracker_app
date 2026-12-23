import 'dart:convert';

import 'package:assignment_tracker_app/model/assignment.dart';
import 'package:assignment_tracker_app/model/assignment_status.dart';
import 'package:assignment_tracker_app/model/availability_block.dart';
import 'package:assignment_tracker_app/model/study_session.dart';
import 'package:assignment_tracker_app/model/subject.dart';
import 'package:assignment_tracker_app/service/assignment_store.dart';
import 'package:assignment_tracker_app/service/availability_store.dart';
import 'package:assignment_tracker_app/service/subject_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late SubjectStore subjects;
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    subjects = SubjectStore();
  });

  test(
    'assignment saves require a title, saved subject and positive effort',
    () async {
      final store = AssignmentStore(subjects);
      final subject = await subjects.add('Math');
      final valid = Assignment(
        id: 1,
        title: 'Quiz',
        subject: subject,
        deadline: DateTime(2020),
      );
      final invalid = valid.withStatus(valid.status);
      invalid.title = '   ';
      await expectLater(store.add(invalid), throwsFormatException);
      invalid.title = 'Quiz';
      for (final hours in [0.0, -1.0, double.nan, double.infinity]) {
        invalid.estimatedEffort = hours;
        await expectLater(store.add(invalid), throwsFormatException);
      }
      final unknown = Assignment(
        id: 1,
        title: 'Quiz',
        subject: Subject(id: 1, name: 'Missing'),
        deadline: valid.deadline,
      );
      await expectLater(store.add(unknown), throwsFormatException);
      expect(store.assignments, isEmpty);
      await store.add(valid);
      await expectLater(store.update(unknown), throwsFormatException);
      invalid.estimatedEffort = 0;
      await expectLater(store.update(invalid), throwsFormatException);
      await store.load();
      expect(store.assignments.single.estimatedEffort, isNull);
      expect(store.assignments.single.subject.name, 'Math');
    },
  );

  test(
    'availability accepts 00:00 to 24:00 and rejects out-of-day times',
    () async {
      final store = AvailabilityStore(AssignmentStore(subjects));
      Future<void> save(int start, int end) => store.save(
        day: Weekday.monday,
        start: Duration(minutes: start),
        end: Duration(minutes: end),
      );
      await expectLater(save(-1, 1), throwsFormatException);
      await expectLater(save(1439, 1441), throwsFormatException);
      await expectLater(
        store.save(
          day: Weekday.monday,
          start: const Duration(seconds: 1),
          end: const Duration(minutes: 1),
        ),
        throwsFormatException,
      );
      await save(0, 1440);
      await store.load();
      expect(store.blocks.single.endTime.inMinutes, 1440);
    },
  );

  test(
    'availability protects bookings spanning adjacent blocks until removed',
    () async {
      final store = AssignmentStore(subjects);
      final availability = AvailabilityStore(store);
      final today = DateTime.now();
      final start = DateTime(today.year, today.month, today.day + 1, 9, 30);
      final day = Weekday.values[start.weekday - 1];
      final assignment = Assignment(
        id: 1,
        title: 'Essay',
        subject: await subjects.add('English'),
        deadline: start.add(const Duration(hours: 3)),
        estimatedEffort: 1,
      );
      await store.add(assignment);
      await availability.save(
        day: day,
        start: const Duration(hours: 9),
        end: const Duration(hours: 10),
      );
      await availability.save(
        day: day,
        start: const Duration(hours: 10),
        end: const Duration(hours: 11),
      );
      final id = availability.blocks.first.id;
      final session = StudySession(
        id: 1,
        assignment: assignment,
        startDateTime: start,
        endDateTime: start.add(const Duration(hours: 1)),
      );
      await store.bookSession(session, availability.blocks);
      await expectLater(availability.delete(id), throwsFormatException);
      await expectLater(
        availability.save(
          id: id,
          day: day,
          start: const Duration(hours: 9),
          end: const Duration(hours: 9, minutes: 59),
        ),
        throwsFormatException,
      );
      await expectLater(
        availability.save(
          id: id,
          day: Weekday.values[start.weekday % 7],
          start: const Duration(hours: 9),
          end: const Duration(hours: 10),
        ),
        throwsFormatException,
      );
      await availability.load();
      expect(
        availability.blocksFor(day).first.endTime,
        const Duration(hours: 10),
      );
      expect(availability.blocksFor(day), hasLength(2));
      await availability.save(
        id: id,
        day: day,
        start: const Duration(hours: 9, minutes: 30),
        end: const Duration(hours: 10),
      );
      await store.deleteSession(session);
      await availability.delete(id);
      expect(availability.blocks, hasLength(1));
    },
  );

  test(
    'assignment edits respect all booked minutes and the latest end',
    () async {
      final store = AssignmentStore(subjects);
      final today = DateTime.now();
      final start = DateTime(today.year, today.month, today.day + 1, 9);
      final end = start.add(const Duration(hours: 2));
      final assignment = Assignment(
        id: 1,
        title: 'Essay',
        subject: await subjects.add('English'),
        deadline: end.add(const Duration(hours: 1)),
        estimatedEffort: 3,
      );
      await store.add(assignment);
      final block = AvailabilityBlock(
        id: 1,
        dayOfWeek: Weekday.values[start.weekday - 1],
        startTime: const Duration(hours: 9),
        endTime: const Duration(hours: 11),
      );
      for (int i = 0; i < 2; i++) {
        await store.bookSession(
          StudySession(
            id: i,
            assignment: assignment,
            startDateTime: start.add(Duration(hours: i)),
            endDateTime: start.add(Duration(hours: i + 1)),
          ),
          [block],
        );
      }
      final edit = assignment.withStatus(assignment.status);
      edit.estimatedEffort = 119 / 60;
      await expectLater(store.update(edit), throwsFormatException);
      edit.estimatedEffort = null;
      await expectLater(store.update(edit), throwsFormatException);
      edit.estimatedEffort = 2;
      edit.deadline = end.subtract(const Duration(minutes: 1));
      await expectLater(store.update(edit), throwsFormatException);
      await store.load();
      expect(store.assignments.single.estimatedMinutes, 180);
      expect(store.assignments.single.deadline, assignment.deadline);
      expect(store.sessions, hasLength(2));
      edit.deadline = end;
      await store.update(edit);
      await store.load();
      expect(store.assignments.single.estimatedMinutes, 120);
      expect(store.sessions.last.assignment.deadline, end);
    },
  );

  test('first launch starts empty and deleted data stays empty', () async {
    final assignments = AssignmentStore(subjects);
    final availability = AvailabilityStore(assignments);

    Future<void> checkEmpty() async {
      await assignments.load();
      await subjects.load(assignments.getAssignmentSubjects);
      await availability.load();
      expect(assignments.assignments, isEmpty);
      expect(assignments.sessions, isEmpty);
      expect(subjects.subjects, isEmpty);
      expect(availability.blocks, isEmpty);
    }

    await checkEmpty();
    final subject = await subjects.add('Math');
    await assignments.add(
      Assignment(
        id: 1,
        title: 'Quiz',
        subject: subject,
        deadline: DateTime(2030),
      ),
    );
    await availability.save(
      day: Weekday.monday,
      start: const Duration(hours: 9),
      end: const Duration(hours: 10),
    );
    await assignments.delete(1);
    await subjects.delete(subject);
    await availability.delete(availability.blocks.single.id);
    await checkEmpty();
  });

  test(
    'subject deletion tracks saved assignments and survives reload',
    () async {
      final store = AssignmentStore(subjects);
      await subjects.load(store.getAssignmentSubjects);
      await subjects.add('History');
      await subjects.add('Literature');
      final geography = await subjects.add('Geography');
      final assignment = Assignment(
        id: 42,
        title: 'Survey',
        subject: Subject(id: 1, name: ' geography '),
        deadline: DateTime(2030),
      );
      await store.add(assignment);
      await expectLater(subjects.delete(geography), throwsFormatException);
      await store.update(assignment.withStatus(AssignmentStatus.completed));
      await expectLater(subjects.delete(geography), throwsFormatException);
      await store.delete(assignment.id);
      await subjects.delete(geography);
      await subjects.delete(subjects.findByName('Literature')!);
      final restored = SubjectStore();
      await restored.load(store.getAssignmentSubjects);
      expect(restored.findByName('Geography'), isNull);
      expect(restored.findByName('Literature'), isNull);
      expect(restored.findByName('History'), isNotNull);
      expect((await restored.add('Geography')).name, 'Geography');
    },
  );

  test('older assignments load without sessions and subjects survive assignment deletion', () async {
    final legacy = Assignment(
      id: 42,
      title: 'Field report',
      subject: Subject(id: 1, name: 'Ecology'),
      deadline: DateTime(2030, 1, 7),
    );
    await SharedPreferencesAsync().setString(
      'assignment_tracker.assignments.v1',
      jsonEncode([legacy.toJson()]),
    );
    final store = AssignmentStore(subjects);
    await store.load();
    expect(store.assignments.single.title, 'Field report');
    expect(store.sessions, isEmpty);
    await subjects.add('History'); // The legacy record also uses ID 1.
    await subjects.load(store.getAssignmentSubjects);
    expect(subjects.findByName('ecology')?.id, isNot(1));
    await expectLater(subjects.add('  ECOLOGY '), throwsFormatException);
    await expectLater(subjects.add(' '), throwsFormatException);
    final physics = await subjects.add('  Physics ');
    await store.delete(42);
    await store.load();
    expect(store.assignments, isEmpty);
    final restored = SubjectStore();
    await restored.load(store.getAssignmentSubjects);
    expect(restored.findByName('physics')?.name, 'Physics');
    expect(restored.findByName('Physics')?.id, physics.id);
    expect(restored.findByName('Ecology'), isNotNull);
  });

  test('availability rejects invalid edits and saves adjacent blocks independently by day', () async {
    final store = AvailabilityStore(AssignmentStore(subjects));
    await store.load();
    Future<void> save(
      int start,
      int end, {
      int? id,
      Weekday day = Weekday.monday,
    }) => store.save(
      id: id,
      day: day,
      start: Duration(hours: start),
      end: Duration(hours: end),
    );
    await save(10, 12);
    await save(8, 10);
    await save(8, 10, day: Weekday.sunday);
    final earlyId = store.blocksFor(Weekday.monday).first.id;
    await expectLater(save(8, 11, id: earlyId), throwsFormatException);
    await expectLater(save(8, 8), throwsFormatException);
    await expectLater(save(9, 8), throwsFormatException);
    await save(7, 10, id: earlyId);
    final restored = AvailabilityStore(AssignmentStore(subjects));
    await restored.load();
    expect(restored.blocksFor(Weekday.monday).map((b) => b.startTime.inHours), [
      7,
      10,
    ]);
    await restored.delete(earlyId);
    await store.load();
    expect(store.blocksFor(Weekday.monday).single.startTime.inHours, 10);
    expect(store.blocksFor(Weekday.sunday).single.startTime.inHours, 8);
  });

  test(
    'session edits, completion, reopening and cascade deletion persist',
    () async {
      final store = AssignmentStore(subjects);
      await store.load();
      final today = DateTime.now();
      final start = DateTime(today.year, today.month, today.day + 3, 9);
      final assignment = Assignment(
        id: 42,
        title: 'Field report',
        subject: await subjects.add('Ecology'),
        deadline: start.add(const Duration(hours: 4)),
        estimatedEffort: 1,
      );
      final blocks = [
        AvailabilityBlock(
          id: 1,
          dayOfWeek: Weekday.values[start.weekday - 1],
          startTime: const Duration(hours: 9),
          endTime: const Duration(hours: 13),
        ),
      ];
      StudySession booking(int offset) => StudySession(
        id: 11,
        assignment: assignment,
        startDateTime: start.add(Duration(hours: offset)),
        endDateTime: start.add(Duration(hours: offset + 1)),
      );
      await store.add(assignment);
      await store.bookSession(booking(0), blocks);
      await store.updateSession(booking(1), blocks);
      await store.update(assignment.withStatus(AssignmentStatus.completed));
      final restored = AssignmentStore(subjects);
      await restored.load();
      expect(
        restored.sessions.single.startDateTime,
        start.add(const Duration(hours: 1)),
      );
      expect(
        restored.sessions.single.assignment.status,
        AssignmentStatus.completed,
      );
      await expectLater(
        restored.updateSession(booking(0), blocks),
        throwsFormatException,
      );
      await restored.update(assignment.withStatus(AssignmentStatus.pending));
      await restored.deleteSession(restored.sessions.single);
      await store.load();
      expect(store.sessions, isEmpty);
      await store.bookSession(booking(1), blocks);
      final other = Assignment(
        id: 43,
        title: 'Lab notes',
        subject: assignment.subject,
        deadline: assignment.deadline,
        estimatedEffort: 1,
      );
      await store.add(other);
      // Session IDs may repeat across different assignments.
      await store.bookSession(booking(2).withAssignment(other), blocks);
      await store.delete(42);
      await restored.load();
      expect(restored.assignments.map((a) => a.id), isNot(contains(42)));
      expect(restored.sessions.single.assignment.id, other.id);
      expect(restored.sessions.single.startDateTime, booking(2).startDateTime);
    },
  );
}
