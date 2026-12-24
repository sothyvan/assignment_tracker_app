import 'package:flutter/material.dart';

import '../model/availability_block.dart';
import '../widgets/shared/date_time_field.dart';
import '../widgets/shared/form_action_bar.dart';
import '../widgets/shared/preview_widgets.dart';
import '../widgets/shared/status_message_section.dart';

class AvailabilityFormScreen extends StatefulWidget {
  const AvailabilityFormScreen({super.key, this.block, required this.onSave});

  final AvailabilityBlock? block;
  final Future<void> Function(Weekday day, Duration start, Duration end) onSave;

  @override
  State<AvailabilityFormScreen> createState() => _AvailabilityFormScreenState();
}

class _AvailabilityFormScreenState extends State<AvailabilityFormScreen> {
  late Weekday _day;
  DateTime? _start;
  DateTime? _end;
  final _endOfDay = DateTime(2000, 1, 2);
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final block = widget.block;
    _day = block?.dayOfWeek ?? Weekday.values[DateTime.now().weekday - 1];
    if (block != null) {
      _start = _pickerTime(block.startTime);
      _end = _pickerTime(block.endTime);
    }
  }

  // DateTimeField needs a date; the weekly schedule only stores the clock time.
  DateTime _pickerTime(Duration time) =>
      DateTime(2000, 1, 1, time.inHours, time.inMinutes.remainder(60));

  Duration _clockTime(DateTime value) =>
      Duration(hours: value.hour, minutes: value.minute);

  void _change(VoidCallback change) => setState(() {
    change();
    _error = null;
  });

  Future<void> _save() async {
    if (_saving) return;
    final start = _start;
    final end = _end;
    if (start == null || end == null) {
      setState(() => _error = 'Choose a start time and an end time.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final endTime = end == _endOfDay
          ? const Duration(days: 1)
          : _clockTime(end);
      await widget.onSave(_day, _clockTime(start), endTime);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save the block. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      PopScope(canPop: !_saving, child: _buildForm(context));

  Widget _buildForm(BuildContext context) => Scaffold(
    appBar: pageHeader(context, 'Availability Block Form'),
    body: Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              Text('Weekday', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              DropdownButtonFormField<Weekday>(
                initialValue: _day,
                isExpanded: true,
                items: [
                  for (final day in Weekday.values)
                    DropdownMenuItem(value: day, child: Text(day.label)),
                ],
                onChanged: _saving
                    ? null
                    : (day) {
                        if (day != null) _change(() => _day = day);
                      },
              ),
              const SizedBox(height: 16),
              AbsorbPointer(
                absorbing: _saving,
                child: Row(
                  children: [
                    Expanded(
                      child: DateTimeField(
                        label: 'Start time',
                        value: _start,
                        pickerMode: DateTimePickerMode.time,
                        onChanged: (value) => _change(() => _start = value),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DateTimeField(
                        label: 'End time',
                        value: _end,
                        endOfDay: _endOfDay,
                        pickerMode: DateTimePickerMode.time,
                        onChanged: (value) => _change(() => _end = value),
                      ),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                StatusMessageSection(
                  title: _error!,
                  message: 'Choose a valid time range for ${_day.label}.',
                ),
              ],
            ],
          ),
        ),
        FormActionBar(
          saveLabel: 'Save block',
          onSave: _saving ? null : _save,
          onCancel: _saving ? null : () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}
