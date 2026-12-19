import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../model/assignment.dart';
import '../model/assignment_status.dart';
import '../model/subject.dart';

class AssignmentStore {
  AssignmentStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _storageKey = 'assignment_tracker.assignments.v1';
  final SharedPreferencesAsync _preferences;
  List<Assignment> _assignments = [];
  Future<void> _pendingWrite = Future<void>.value();

  List<Assignment> get assignments => List.unmodifiable(_assignments);

  Future<void> load() async {
    final stored = await _preferences.getString(_storageKey);
    if (stored == null) {
      final samples = _sampleAssignments();
      await _persist(samples);
      _assignments = samples;
      return;
    }

    final decoded = jsonDecode(stored) as List<dynamic>;
    _assignments = decoded
        .map((entry) => Assignment.fromJson(entry as Map<String, dynamic>))
        .toList();
  }

  Future<void> add(Assignment assignment) =>
      _write((current) => [...current, assignment]);

  Future<void> update(Assignment assignment) => _write((current) {
    final index = current.indexWhere((item) => item.id == assignment.id);
    if (index == -1) throw StateError('Assignment no longer exists.');
    return [...current]..[index] = assignment;
  });

  Future<void> delete(int id) =>
      _write((current) => current.where((item) => item.id != id).toList());

  Future<void> _write(List<Assignment> Function(List<Assignment>) change) {
    final write = _pendingWrite.then((_) async {
      final updated = change(_assignments);
      await _persist(updated);
      _assignments = updated;
    });
    // Report this write's error to its caller while allowing later writes to run.
    _pendingWrite = write.catchError((Object _) {});
    return write;
  }

  Future<void> _persist(List<Assignment> assignments) async {
    final encoded = jsonEncode(
      assignments.map((assignment) => assignment.toJson()).toList(),
    );
    await _preferences.setString(_storageKey, encoded);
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
