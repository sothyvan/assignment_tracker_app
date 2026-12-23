import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../model/assignment.dart';
import '../model/availability_block.dart';
import '../model/study_session.dart';
import '../model/subject.dart';
import 'study_planning_service.dart';
import 'subject_store.dart';
import 'write_queue.dart';

class AssignmentStore {
  AssignmentStore(this._subjects, {SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _storageKey = 'assignment_tracker.assignments.v1';
  final SubjectStore _subjects;
  final SharedPreferencesAsync _preferences;
  List<Assignment> _assignments = [];
  List<StudySession> _sessions = [];
  final _writes = WriteQueue();

  List<Assignment> get assignments => List.unmodifiable(_assignments);
  List<StudySession> get sessions => List.unmodifiable(_sessions);

  List<Subject> getAssignmentSubjects() {
    return _assignments.map((assignment) => assignment.subject).toList();
  }

  List<StudySession> sessionsExcept(StudySession session) {
    return _sessions.where((saved) => !session.hasSameIdAs(saved)).toList();
  }

  Future<void> load() async {
    final stored = await _preferences.getString(_storageKey);
    if (stored == null) {
      _assignments = [];
      _sessions = [];
      return;
    }

    final assignments = <Assignment>[];
    final sessions = <StudySession>[];
    for (final entry in jsonDecode(stored) as List<dynamic>) {
      final assignment = Assignment.fromJson(entry as Map<String, dynamic>);
      assignments.add(assignment);
      for (final session in entry['sessions'] as List<dynamic>? ?? const []) {
        sessions.add(
          StudySession.fromJson(session as Map<String, dynamic>, assignment),
        );
      }
    }
    _assignments = assignments;
    _sessions = sessions;
  }

  void _validateAssignment(Assignment assignment) {
    if (assignment.title.trim().isEmpty) {
      throw const FormatException('Enter an assignment title.');
    }
    // Older assignments can have a different ID for the same subject name.
    if (_subjects.findByName(assignment.subject.name) == null) {
      throw const FormatException('Choose a saved subject.');
    }
    final hours = assignment.estimatedEffort;
    if (hours != null && (!hours.isFinite || hours < 1 / 60)) {
      throw const FormatException(
        'Estimated effort must be at least one minute.',
      );
    }
  }

  Future<void> add(Assignment assignment) {
    return _writes.enqueue(() {
      _validateAssignment(assignment);
      final updated = _assignments.toList();
      updated.add(assignment);
      return _persist(updated, _sessions);
    });
  }

  Future<void> update(Assignment assignment) {
    return _writes.enqueue(() {
      final index = _assignments.indexWhere(
        (saved) => saved.id == assignment.id,
      );
      if (index == -1) throw StateError('Assignment no longer exists.');

      _validateAssignment(assignment);
      final conflict = StudyPlanningService().assignmentConflict(
        assignment,
        _sessions,
      );
      if (conflict != null) throw FormatException(conflict);

      final updated = _assignments.toList();
      updated[index] = assignment;

      // Bookings must show the updated title and completion status too.
      final sessions = _sessions.map((session) {
        if (session.assignment.id == assignment.id) {
          return session.withAssignment(assignment);
        }
        return session;
      }).toList();
      return _persist(updated, sessions);
    });
  }

  Future<void> delete(int id) {
    return _writes.enqueue(() {
      final assignments = _assignments.where((item) => item.id != id).toList();
      final sessions = _sessions
          .where((session) => session.assignment.id != id)
          .toList();
      return _persist(assignments, sessions);
    });
  }

  Future<void> bookSession(
    StudySession session,
    List<AvailabilityBlock> blocks,
  ) {
    return _writes.enqueue(() {
      final booking = _validateSession(session, blocks, _sessions);
      final updated = _sessions.toList();
      updated.add(booking);
      return _persist(_assignments, updated);
    });
  }

  Future<void> updateSession(
    StudySession session,
    List<AvailabilityBlock> blocks,
  ) {
    return _writes.enqueue(() {
      final index = _sessions.indexWhere(session.hasSameIdAs);
      if (index == -1) throw StateError('Study session no longer exists.');

      // A booking cannot conflict with its own previous time.
      final sessions = _sessions.toList();
      sessions.removeAt(index);
      final updated = _validateSession(session, blocks, sessions);
      sessions.insert(index, updated);
      return _persist(_assignments, sessions);
    });
  }

  Future<void> deleteSession(StudySession session) {
    return _writes.enqueue(() {
      return _persist(_assignments, sessionsExcept(session));
    });
  }

  StudySession _validateSession(
    StudySession session,
    List<AvailabilityBlock> blocks,
    List<StudySession> existingSessions,
  ) {
    final current = _assignments.firstWhere(
      (saved) => saved.id == session.assignment.id,
      orElse: () => throw StateError('Assignment no longer exists.'),
    );
    final booking = session.withAssignment(current);
    final error = StudyPlanningService().validateBooking(
      newSession: booking,
      availabilityBlocks: blocks,
      existingSessions: existingSessions,
    );
    if (error != null) throw FormatException(error);
    return booking;
  }

  Future<void> _persist(
    List<Assignment> assignments,
    List<StudySession> sessions,
  ) async {
    // Use a single write so assignment deletion also removes its bookings.
    final byAssignment = <int, List<StudySession>>{};
    for (final session in sessions) {
      final id = session.assignment.id;
      if (!byAssignment.containsKey(id)) {
        byAssignment[id] = [];
      }
      byAssignment[id]!.add(session);
    }

    final records = <Map<String, Object?>>[];
    for (final assignment in assignments) {
      final record = assignment.toJson();
      record['sessions'] = byAssignment[assignment.id] ?? [];
      records.add(record);
    }
    final encoded = jsonEncode(records);
    await _preferences.setString(_storageKey, encoded);
    _assignments = assignments;
    _sessions = sessions;
  }
}
