import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../model/subject.dart';
import 'write_queue.dart';

class SubjectStore {
  final _preferences = SharedPreferencesAsync();
  static const _storageKey = 'assignment_tracker.subjects.v1';
  List<Subject> _subjects = [];
  // Read the latest subjects whenever an assignment is edited or deleted.
  List<Subject> Function() _getAssignmentSubjects = () => [];
  final _writes = WriteQueue();

  List<Subject> get subjects => List.unmodifiable(_subjects);

  String _nameKey(String name) => name.trim().toLowerCase();

  Subject? findByName(String name) {
    final key = _nameKey(name);
    for (final subject in _subjects) {
      if (_nameKey(subject.name) == key) return subject;
    }
    return null;
  }

  Future<void> load(List<Subject> Function() getAssignmentSubjects) async {
    _getAssignmentSubjects = getAssignmentSubjects;
    final stored = await _preferences.getString(_storageKey);
    if (stored == null) {
      _subjects = [];
    } else {
      final saved = <Subject>[];
      for (final entry in jsonDecode(stored) as List<dynamic>) {
        saved.add(Subject.fromJson(entry as Map<String, dynamic>));
      }
      _subjects = saved;
    }

    // Older assignments stored their subject inside the assignment record.
    final originalCount = _subjects.length;
    for (final subject in _getAssignmentSubjects()) {
      if (findByName(subject.name) != null) continue;
      final idTaken = _subjects.any((saved) => saved.id == subject.id);
      final id = idTaken ? _nextId() : subject.id;
      _subjects.add(Subject(id: id, name: subject.name.trim()));
    }
    if (originalCount != _subjects.length) {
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

  Future<Subject> add(String name) {
    return _writes.enqueue(() async {
      final error = validateName(name);
      if (error != null) throw FormatException(error);
      final subject = Subject(id: _nextId(), name: name.trim());
      final updated = _subjects.toList();
      updated.add(subject);
      await _persist(updated);
      _subjects = updated;
      return subject;
    });
  }

  String? validateDelete(Subject subject) {
    // Legacy assignments can have a different ID for the same subject name.
    final key = _nameKey(subject.name);
    final linked = _getAssignmentSubjects().any(
      (saved) => _nameKey(saved.name) == key,
    );
    if (linked) {
      return 'Change the subject on linked assignments before deleting it.';
    }
    return null;
  }

  Future<void> delete(Subject subject) {
    return _writes.enqueue(() async {
      final error = validateDelete(subject);
      if (error != null) throw FormatException(error);
      final updated = _subjects.toList();
      if (!updated.remove(subject)) {
        throw StateError('Subject no longer exists.');
      }
      await _persist(updated);
      _subjects = updated;
    });
  }

  int _nextId() {
    int next = 1;
    for (final subject in _subjects) {
      if (subject.id >= next) next = subject.id + 1;
    }
    return next;
  }

  Future<void> _persist(List<Subject> subjects) =>
      _preferences.setString(_storageKey, jsonEncode(subjects));
}
