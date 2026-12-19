import 'package:flutter/material.dart';

import '../widgets/shared/date_time_field.dart';
import '../widgets/shared/form_action_bar.dart';
import '../widgets/shared/status_message_section.dart';

class AvailabilityFormScreen extends StatefulWidget {
  const AvailabilityFormScreen({super.key, this.isEditing = false});

  final bool isEditing;

  @override
  State<AvailabilityFormScreen> createState() => _AvailabilityFormScreenState();
}

class _AvailabilityFormScreenState extends State<AvailabilityFormScreen> {
  String _weekday = 'Wednesday';
  DateTime? _start = DateTime(2026, 12, 2, 16);
  DateTime? _end = DateTime(2026, 12, 2, 18);
  bool _showError = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.isEditing
            ? 'Availability Block Form'
            : 'Availability Block Form',
      ),
    ),
    body: Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              Text('Weekday', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _weekday,
                isExpanded: true,
                decoration: const InputDecoration(),
                items: const [
                  DropdownMenuItem(value: 'Monday', child: Text('Monday')),
                  DropdownMenuItem(value: 'Tuesday', child: Text('Tuesday')),
                  DropdownMenuItem(
                    value: 'Wednesday',
                    child: Text('Wednesday'),
                  ),
                  DropdownMenuItem(value: 'Thursday', child: Text('Thursday')),
                  DropdownMenuItem(value: 'Friday', child: Text('Friday')),
                  DropdownMenuItem(value: 'Saturday', child: Text('Saturday')),
                  DropdownMenuItem(value: 'Sunday', child: Text('Sunday')),
                ],
                onChanged: (value) =>
                    setState(() => _weekday = value ?? _weekday),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DateTimeField(
                      label: 'Start time',
                      value: _start,
                      pickerMode: DateTimePickerMode.time,
                      onChanged: (value) => setState(() => _start = value),
                      displayValue: '4:00 PM',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DateTimeField(
                      label: 'End time',
                      value: _end,
                      pickerMode: DateTimePickerMode.time,
                      onChanged: (value) => setState(() => _end = value),
                      displayValue: '6:00 PM',
                    ),
                  ),
                ],
              ),
              if (_showError) ...[
                const SizedBox(height: 8),
                StatusMessageSection(
                  title: 'This block overlaps an existing block.',
                  message: '$_weekday, 4:00-6:00 PM is available.',
                ),
              ],
            ],
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(8),
          child: FormActionBar(
            saveLabel: 'Save block',
            onSave: () => setState(() => _showError = true),
            onCancel: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    ),
  );
}
