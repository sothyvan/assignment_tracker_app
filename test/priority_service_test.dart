import 'package:assignment_tracker_app/model/assignment.dart';
import 'package:assignment_tracker_app/model/assignment_priority.dart';
import 'package:assignment_tracker_app/model/assignment_status.dart';
import 'package:assignment_tracker_app/model/subject.dart';
import 'package:assignment_tracker_app/service/priority_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2030, 1, 7, 9);
  final service = PriorityService();
  late Assignment assignment;
  setUp(() {
    assignment = Assignment(
      id: 1,
      title: 'Essay',
      subject: Subject(id: 1, name: 'History'),
      estimatedEffort: 1.5,
      deadline: now,
    );
  });

  for (final (slack, expected) in [
    (const Duration(minutes: -30), AssignmentPriority.high),
    (const Duration(hours: 24), AssignmentPriority.high),
    (const Duration(hours: 24, milliseconds: 1), AssignmentPriority.medium),
    (const Duration(hours: 72), AssignmentPriority.medium),
    (const Duration(hours: 72, milliseconds: 1), AssignmentPriority.low),
  ]) {
    test('90 minutes of effort and $slack slack gives ${expected.name}', () {
      assignment.deadline = now.add(const Duration(minutes: 90)).add(slack);
      expect(service.calculatePriority(assignment, now: now), expected);
    });
  }

  test(
    'due in 25 hours, raising effort from 30 to 60 minutes makes priority High',
    () {
      assignment.deadline = now.add(const Duration(hours: 25));
      assignment.estimatedEffort = 0.5;
      expect(
        service.calculatePriority(assignment, now: now),
        AssignmentPriority.medium,
      );
      assignment.estimatedEffort = 1;
      expect(
        service.calculatePriority(assignment, now: now),
        AssignmentPriority.high,
      );
    },
  );

  test('overdue takes precedence over missing effort until completion', () {
    assignment.estimatedEffort = null;
    final before = now.subtract(const Duration(minutes: 1));
    expect(service.isOverdue(assignment, now: before), isFalse);
    expect(
      service.calculatePriority(assignment, now: before),
      AssignmentPriority.notSet,
    );
    expect(service.isOverdue(assignment, now: now), isTrue);
    expect(
      service.calculatePriority(assignment, now: now),
      AssignmentPriority.high,
    );
    assignment.status = AssignmentStatus.completed;
    expect(service.isOverdue(assignment, now: now), isFalse);
    expect(service.calculatePriority(assignment, now: now), isNull);
  });
}
