import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../model/subject.dart';
import 'write_queue.dart';

class SubjectStore {
  final _preferences = SharedPreferencesAsync();
  static const _storageKey = 'assignment_tracker.subjects.v1';
  List<Subject> _subjects = [];
  Iterable<Subject> _assignmentSubjects = const [];
  final _writes = WriteQueue();

  List<Subject> get subjects => List.unmodifiable(_subjects);

  String _nameKey(String name) => name.trim().toLowerCase();

  Subject? findByName(String name) {
    final key = _nameKey(name);
    return _subjects.where((s) => _nameKey(s.name) == key).firstOrNull;
  }

  Future<void> load(Iterable<Subject> assignmentSubjects) async {
    _assignmentSubjects = assignmentSubjects;
    final stored = await _preferences.getString(_storageKey);
    _subjects = stored == null
        ? [
            Subject(id: 1, name: 'History'),
            Subject(id: 2, name: 'Biology'),
            Subject(id: 3, name: 'Statistics'),
            Subject(id: 4, name: 'Literature'),
          ]
        : (jsonDecode(stored) as List<dynamic>)
              .map((entry) => Subject.fromJson(entry as Map<String, dynamic>))
              .toList();

    // Older assignments stored their subject inside the assignment record.
    final originalCount = _subjects.length;
    for (final subject in assignmentSubjects) {
      if (findByName(subject.name) != null) continue;
      final id = _subjects.any((s) => s.id == subject.id)
          ? _nextId()
          : subject.id;
      _subjects.add(Subject(id: id, name: subject.name.trim()));
    }
    if (stored == null || originalCount != _subjects.length) {
      await _persist(_subjects);
    }
  }

  String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) return 'Enter a subject name.';
    if (findByName(value) != null) {
      return 'A subject with this name already exists.';
    }
    return null;
  }

  Future<Subject> add(String name) => _writes.enqueue(() async {
    final error = validateName(name);
    if (error != null) throw FormatException(error);
    final subject = Subject(id: _nextId(), name: name.trim());
    final updated = [..._subjects, subject];
    await _persist(updated);
    _subjects = updated;
    return subject;
  });

  String? validateDelete(Subject subject) {
    // Legacy assignments can have a different ID for the same subject name.
    final key = _nameKey(subject.name);
    if (_assignmentSubjects.any((saved) => _nameKey(saved.name) == key)) {
      return 'Change the subject on linked assignments before deleting it.';
    }
    return null;
  }

  Future<void> delete(Subject subject) => _writes.enqueue(() async {
    final error = validateDelete(subject);
    if (error != null) throw FormatException(error);
    final updated = [..._subjects];
    if (!updated.remove(subject)) throw StateError('Subject no longer exists.');
    await _persist(updated);
    _subjects = updated;
  });

  int _nextId() =>
      _subjects.fold<int>(0, (maxId, s) => s.id > maxId ? s.id : maxId) + 1;

  Future<void> _persist(List<Subject> subjects) => _preferences.setString(
    _storageKey,
    jsonEncode(subjects.map((s) => s.toJson()).toList()),
  );
}
