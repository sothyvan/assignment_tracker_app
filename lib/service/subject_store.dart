import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../model/subject.dart';

class SubjectStore {
  final _preferences = SharedPreferencesAsync();
  static const _storageKey = 'assignment_tracker.subjects.v1';
  List<Subject> _subjects = [];
  Future<void> _pendingWrite = Future<void>.value();

  List<Subject> get subjects => List.unmodifiable(_subjects);

  Subject? findByName(String name) {
    final key = name.trim().toLowerCase();
    return _subjects
        .where((s) => s.name.trim().toLowerCase() == key)
        .firstOrNull;
  }

  Future<void> load(Iterable<Subject> assignmentSubjects) async {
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

  Future<Subject> add(String name) {
    final write = _pendingWrite.then((_) async {
      final error = validateName(name);
      if (error != null) throw FormatException(error);
      final subject = Subject(id: _nextId(), name: name.trim());
      final updated = [..._subjects, subject];
      await _persist(updated);
      _subjects = updated;
      return subject;
    });
    _pendingWrite = write.then<void>((_) {}, onError: (Object _) {});
    return write;
  }

  int _nextId() =>
      _subjects.fold<int>(0, (maxId, s) => s.id > maxId ? s.id : maxId) + 1;

  Future<void> _persist(List<Subject> subjects) => _preferences.setString(
    _storageKey,
    jsonEncode(subjects.map((s) => s.toJson()).toList()),
  );
}
