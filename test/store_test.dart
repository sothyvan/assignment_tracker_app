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
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('first launch starts empty and deleted data stays empty', () async {
    final assignments = AssignmentStore();
    final subjects = SubjectStore();
    final availability = AvailabilityStore();

    Future<void> checkEmpty() async {
      await assignments.load();
      await subjects.load(assignments.assignmentSubjects);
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
      final store = AssignmentStore();
      final subjects = SubjectStore();
      await subjects.load(store.assignmentSubjects);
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
      await restored.load(store.assignmentSubjects);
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
    final store = AssignmentStore();
    await store.load();
    expect(store.assignments.single.title, 'Field report');
    expect(store.sessions, isEmpty);
    final subjects = SubjectStore();
    await subjects.add('History'); // The legacy record also uses ID 1.
    await subjects.load(store.assignments.map((a) => a.subject));
    expect(subjects.findByName('ecology')?.id, isNot(1));
    await expectLater(subjects.add('  ECOLOGY '), throwsFormatException);
    await expectLater(subjects.add(' '), throwsFormatException);
    final physics = await subjects.add('  Physics ');
    await store.delete(42);
    await store.load();
    expect(store.assignments, isEmpty);
    final restored = SubjectStore();
    await restored.load([]);
    expect(restored.findByName('physics')?.name, 'Physics');
    expect(restored.findByName('Physics')?.id, physics.id);
    expect(restored.findByName('Ecology'), isNotNull);
  });

  test('availability rejects invalid edits and saves adjacent blocks independently by day', () async {
    final store = AvailabilityStore();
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
    final restored = AvailabilityStore();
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
      final store = AssignmentStore();
      await store.load();
      final today = DateTime.now();
      final start = DateTime(today.year, today.month, today.day + 3, 9);
      final assignment = Assignment(
        id: 42,
        title: 'Field report',
        subject: Subject(id: 4, name: 'Ecology'),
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
      final restored = AssignmentStore();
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
