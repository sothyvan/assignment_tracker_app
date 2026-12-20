import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../model/assignment.dart';
import '../model/assignment_status.dart';
import '../model/availability_block.dart';
import '../model/study_session.dart';
import '../model/subject.dart';
import 'study_planning_service.dart';

class AssignmentStore {
  AssignmentStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _storageKey = 'assignment_tracker.assignments.v1';
  final SharedPreferencesAsync _preferences;
  List<Assignment> _assignments = [];
  List<StudySession> _sessions = [];
  Future<void> _pendingWrite = Future<void>.value();

  List<Assignment> get assignments => List.unmodifiable(_assignments);
  List<StudySession> get sessions => List.unmodifiable(_sessions);

  Future<void> load() async {
    final stored = await _preferences.getString(_storageKey);
    if (stored == null) {
      final samples = _sampleAssignments();
      await _persist(samples, []);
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

  Future<void> add(Assignment assignment) =>
      _write(() => _persist([..._assignments, assignment], _sessions));

  Future<void> update(Assignment assignment) => _write(() {
    final index = _assignments.indexWhere((item) => item.id == assignment.id);
    if (index == -1) throw StateError('Assignment no longer exists.');
    final updated = [..._assignments]..[index] = assignment;
    return _persist(updated, [
      for (final session in _sessions)
        if (session.assignment.id == assignment.id)
          session.withAssignment(assignment)
        else
          session,
    ]);
  });

  Future<void> delete(int id) => _write(
    () => _persist(
      _assignments.where((item) => item.id != id).toList(),
      _sessions.where((session) => session.assignment.id != id).toList(),
    ),
  );

  Future<void> bookSession(
    StudySession session,
    List<AvailabilityBlock> blocks,
  ) => _write(() {
    final booking = _validateSession(session, blocks, _sessions);
    return _persist(_assignments, [..._sessions, booking]);
  });

  Future<void> updateSession(
    StudySession session,
    List<AvailabilityBlock> blocks,
  ) => _write(() {
    final index = _sessions.indexWhere(
      (saved) =>
          saved.id == session.id &&
          saved.assignment.id == session.assignment.id,
    );
    if (index == -1) throw StateError('Study session no longer exists.');

    final others = [..._sessions]..removeAt(index);
    final updated = _validateSession(session, blocks, others);
    final sessions = [..._sessions]..[index] = updated;
    return _persist(_assignments, sessions);
  });

  Future<void> deleteSession(StudySession session) => _write(
    () => _persist(
      _assignments,
      _sessions
          .where(
            (saved) =>
                saved.id != session.id ||
                saved.assignment.id != session.assignment.id,
          )
          .toList(),
    ),
  );

  StudySession _validateSession(
    StudySession session,
    List<AvailabilityBlock> blocks,
    List<StudySession> existingSessions,
  ) {
    final current = _assignments.firstWhere(
      (a) => a.id == session.assignment.id,
    );
    final booking = session.withAssignment(current);
    final error = StudyplanningService().validateBooking(
      newSession: booking,
      availabilityBlocks: blocks,
      existingSessions: existingSessions,
    );
    if (error != null) throw FormatException(error);
    return booking;
  }

  Future<void> _write(Future<void> Function() change) {
    final write = _pendingWrite.then((_) => change());
    // Report this write's error to its caller while allowing later writes to run.
    _pendingWrite = write.catchError((Object _) {});
    return write;
  }

  Future<void> _persist(
    List<Assignment> assignments,
    List<StudySession> sessions,
  ) async {
    // Use a single write so assignment deletion also removes its bookings.
    final byAssignment = <int, List<StudySession>>{};
    for (final session in sessions) {
      (byAssignment[session.assignment.id] ??= []).add(session);
    }
    final encoded = jsonEncode([
      for (final assignment in assignments)
        {...assignment.toJson(), 'sessions': byAssignment[assignment.id] ?? []},
    ]);
    await _preferences.setString(_storageKey, encoded);
    _assignments = assignments;
    _sessions = sessions;
  }

  List<Assignment> _sampleAssignments() {
    final now = DateTime.now();
    return [
      Assignment(
        id: 1,
        title: 'History essay',
        subject: Subject(id: 1, name: 'History'),
        deadline: DateTime(now.year, now.month, now.day + 2, 17),
        estimatedEffort: 2,
        status: AssignmentStatus.pending,
        description: 'Compare two primary sources.',
      ),
      Assignment(
        id: 2,
        title: 'Lab reflection',
        subject: Subject(id: 2, name: 'Biology'),
        deadline: now.subtract(const Duration(hours: 1)),
        estimatedEffort: 1,
        status: AssignmentStatus.pending,
        description: 'Summarize the lab results.',
      ),
      Assignment(
        id: 3,
        title: 'Statistics quiz',
        subject: Subject(id: 3, name: 'Statistics'),
        deadline: DateTime(now.year, now.month, now.day + 1, 17),
        estimatedEffort: 0.75,
        status: AssignmentStatus.completed,
        description: 'Chapter 4 practice quiz.',
      ),
    ];
  }
}
