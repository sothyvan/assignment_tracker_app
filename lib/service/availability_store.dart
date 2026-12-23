import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../model/availability_block.dart';
import 'assignment_store.dart';
import 'study_planning_service.dart';
import 'write_queue.dart';

class AvailabilityStore {
  AvailabilityStore(this.assignments);

  final AssignmentStore assignments;
  final _preferences = SharedPreferencesAsync();
  static const _key = 'assignment_tracker.availability.v1';
  List<AvailabilityBlock> _blocks = [];
  final _writes = WriteQueue();

  List<AvailabilityBlock> get blocks => List.unmodifiable(_blocks);

  List<AvailabilityBlock> blocksFor(Weekday day) {
    final result = _blocks.where((block) => block.dayOfWeek == day).toList();
    result.sort((a, b) => a.startTime.compareTo(b.startTime));
    return result;
  }

  Future<void> load() async {
    final stored = await _preferences.getString(_key);
    if (stored == null) {
      _blocks = [];
      return;
    }
    final saved = <AvailabilityBlock>[];
    for (final entry in jsonDecode(stored) as List<dynamic>) {
      final block = AvailabilityBlock.fromJson(entry as Map<String, dynamic>);
      _validateTimes(block.startTime, block.endTime);
      saved.add(block);
    }
    _blocks = saved;
  }

  void _validateTimes(Duration start, Duration end) {
    if (start < Duration.zero || end > const Duration(days: 1)) {
      throw const FormatException('Choose times between 00:00 and 24:00.');
    }
    if (start.inMicroseconds % Duration.microsecondsPerMinute != 0 ||
        end.inMicroseconds % Duration.microsecondsPerMinute != 0) {
      throw const FormatException('Use whole minutes for availability.');
    }
    if (start >= end) {
      throw const FormatException('Start time must be earlier than end time.');
    }
  }

  Future<void> save({
    int? id,
    required Weekday day,
    required Duration start,
    required Duration end,
  }) {
    return _writes.enqueue(() {
      _validateTimes(start, end);
      if (id != null && !_blocks.any((block) => block.id == id)) {
        throw StateError('This availability block no longer exists.');
      }
      final updated = _withoutBlock(id);
      final overlaps = updated.any(
        (block) =>
            block.dayOfWeek == day &&
            start < block.endTime &&
            block.startTime < end,
      );
      if (overlaps) {
        throw const FormatException('This block overlaps an existing block.');
      }
      final saved = AvailabilityBlock(
        id: id ?? _nextId(),
        dayOfWeek: day,
        startTime: start,
        endTime: end,
      );
      updated.add(saved);
      return _persist(updated);
    });
  }

  List<AvailabilityBlock> _withoutBlock(int? id) {
    return _blocks.where((block) => block.id != id).toList();
  }

  Future<void> delete(int id) {
    return _writes.enqueue(() {
      return _persist(_withoutBlock(id));
    });
  }

  int _nextId() {
    int next = 1;
    for (final block in _blocks) {
      if (block.id >= next) next = block.id + 1;
    }
    return next;
  }

  Future<void> _persist(List<AvailabilityBlock> updated) async {
    final conflict = StudyPlanningService().availabilityConflict(
      _blocks,
      updated,
      assignments.sessions,
    );
    if (conflict != null) throw FormatException(conflict);
    await _preferences.setString(_key, jsonEncode(updated));
    _blocks = updated;
  }
}
