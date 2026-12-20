import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../model/availability_block.dart';
import 'write_queue.dart';

class AvailabilityStore {
  final _preferences = SharedPreferencesAsync();
  static const _key = 'assignment_tracker.availability.v1';
  List<AvailabilityBlock> _blocks = [];
  final _writes = WriteQueue();

  List<AvailabilityBlock> get blocks => List.unmodifiable(_blocks);

  List<AvailabilityBlock> blocksFor(Weekday day) =>
      _blocks.where((block) => block.dayOfWeek == day).toList()
        ..sort((a, b) => a.startTime.compareTo(b.startTime));

  Future<void> load() async {
    final stored = await _preferences.getString(_key);
    if (stored == null) {
      await _persist([
        AvailabilityBlock(
          id: 1,
          dayOfWeek: Weekday.wednesday,
          startTime: const Duration(hours: 16),
          endTime: const Duration(hours: 18),
        ),
        AvailabilityBlock(
          id: 2,
          dayOfWeek: Weekday.friday,
          startTime: const Duration(hours: 13, minutes: 30),
          endTime: const Duration(hours: 14, minutes: 30),
        ),
      ]);
      return;
    }
    _blocks = (jsonDecode(stored) as List<dynamic>)
        .map((item) => AvailabilityBlock.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> save({
    int? id,
    required Weekday day,
    required Duration start,
    required Duration end,
  }) => _writes.enqueue(() {
    if (start >= end) {
      throw const FormatException('Start time must be earlier than end time.');
    }
    if (_blocks.any(
      (block) =>
          block.id != id &&
          block.dayOfWeek == day &&
          start < block.endTime &&
          block.startTime < end,
    )) {
      throw const FormatException('This block overlaps an existing block.');
    }
    if (id != null && !_blocks.any((block) => block.id == id)) {
      throw StateError('This availability block no longer exists.');
    }
    final saved = AvailabilityBlock(
      id: id ?? _nextId(),
      dayOfWeek: day,
      startTime: start,
      endTime: end,
    );
    return _persist([
      for (final block in _blocks)
        if (block.id != id) block,
      saved,
    ]);
  });

  Future<void> delete(int id) => _writes.enqueue(
    () => _persist(_blocks.where((block) => block.id != id).toList()),
  );

  int _nextId() =>
      _blocks.fold<int>(
        0,
        (maxId, block) => block.id > maxId ? block.id : maxId,
      ) +
      1;

  Future<void> _persist(List<AvailabilityBlock> updated) async {
    await _preferences.setString(_key, jsonEncode(updated));
    _blocks = updated;
  }
}
