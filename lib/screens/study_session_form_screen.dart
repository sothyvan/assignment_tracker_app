import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../model/assignment.dart';
import '../model/study_session.dart';
import '../service/study_planning_service.dart';
import '../utils/date_formatters.dart';
import '../widgets/shared/date_time_field.dart';
import '../widgets/shared/form_action_bar.dart';
import '../widgets/shared/status_message_section.dart';

class StudySessionFormScreen extends StatefulWidget {
  const StudySessionFormScreen({
    super.key,
    required this.assignment,
    required this.capacity,
    required this.onBook,
    this.initialSession,
  });

  final Assignment assignment;
  final StudyCapacity capacity;
  final Future<void> Function(StudySession) onBook;
  final StudySession? initialSession;

  @override
  State<StudySessionFormScreen> createState() => _StudySessionFormScreenState();
}

class _StudySessionFormScreenState extends State<StudySessionFormScreen> {
  late DateTime _date;
  late DateTime _start;
  late DateTime _end;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final session = widget.initialSession;
    if (session != null) {
      _date = session.startDateTime;
      _start = session.startDateTime;
      _end = session.endDateTime;
    } else {
      final first = widget.capacity.windows.first;
      _date = first.start;
      _suggestTimes(first);
    }
  }

  void _suggestTimes(StudyWindow window) {
    _start = window.start;
    final minutes = math.min(60, widget.capacity.remainingMinutes);
    final suggested = _start.add(Duration(minutes: minutes));
    _end = suggested.isBefore(window.end) ? suggested : window.end;
  }

  Iterable<StudyWindow> get _windowsForDate => widget.capacity.windows.where(
    (window) => DateUtils.isSameDay(window.start, _date),
  );

  void _selectDate(DateTime? date) {
    if (date == null || DateUtils.isSameDay(date, _date)) return;
    setState(() {
      _date = date;
      _error = null;
      final first = _windowsForDate.firstOrNull;
      if (first != null) _suggestTimes(first);
    });
  }

  DateTime _onDate(DateTime time) =>
      DateTime(_date.year, _date.month, _date.day, time.hour, time.minute);

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final session = StudySession(
      id: widget.initialSession?.id ?? DateTime.now().microsecondsSinceEpoch,
      assignment: widget.assignment,
      startDateTime: _onDate(_start),
      endDateTime: _onDate(_end),
    );
    try {
      await widget.onBook(session);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
      return;
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not save the session. Please try again.',
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final windows = _windowsForDate.toList();
    final ranges = windows.map(
      (window) => formatTimeRange(context, window.start, window.end),
    );
    final hint = windows.isEmpty
        ? 'No free time on this date before the deadline.'
        : 'Available ${formatDueDate(_date, includeTime: false)}: ${ranges.join(', ')}.';
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: const Text('Study Session Form')),
        body: Column(
          children: [
            Expanded(
              child: AbsorbPointer(
                absorbing: _saving,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  children: [
                    Text(
                      widget.assignment.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '${widget.capacity.remainingMinutes} minutes left to book',
                    ),
                    const SizedBox(height: 16),
                    DateTimeField(
                      label: 'Date',
                      value: _date,
                      pickerMode: DateTimePickerMode.date,
                      onChanged: _selectDate,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: DateTimeField(
                            label: 'Start time',
                            value: _start,
                            pickerMode: DateTimePickerMode.time,
                            useTimeWheel: true,
                            onChanged: (value) => setState(() {
                              _start = value ?? _start;
                              _error = null;
                            }),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DateTimeField(
                            label: 'End time',
                            value: _end,
                            pickerMode: DateTimePickerMode.time,
                            useTimeWheel: true,
                            onChanged: (value) => setState(() {
                              _end = value ?? _end;
                              _error = null;
                            }),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_error != null)
                      StatusMessageSection(title: _error!, message: hint)
                    else
                      Text(hint),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(8),
              child: FormActionBar(
                saveLabel: 'Save session',
                onSave: _saving ? null : _save,
                onCancel: _saving ? null : () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
