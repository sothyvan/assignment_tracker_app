import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../model/availability_block.dart';

class AvailabilityStore {
  final _preferences = SharedPreferencesAsync();
  static const _key = 'assignment_tracker.availability.v1';
  List<AvailabilityBlock> _blocks = [];
  Future<void> _pendingWrite = Future<void>.value();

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
  }) => _write(() {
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
      id:
          id ??
          _blocks.fold<int>(
                0,
                (highest, block) => block.id > highest ? block.id : highest,
              ) +
              1,
      dayOfWeek: day,
      startTime: start,
      endTime: end,
    );
    return [
      for (final block in _blocks)
        if (block.id != id) block,
      saved,
    ];
  });

  Future<void> delete(int id) =>
      _write(() => _blocks.where((block) => block.id != id).toList());

  Future<void> _write(List<AvailabilityBlock> Function() change) {
    final write = _pendingWrite.then((_) => _persist(change()));
    _pendingWrite = write.catchError((Object _) {});
    return write;
  }

  Future<void> _persist(List<AvailabilityBlock> updated) async {
    await _preferences.setString(_key, jsonEncode(updated));
    _blocks = updated;
  }
}
