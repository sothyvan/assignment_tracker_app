import 'package:flutter/material.dart';

import '../widgets/shared/date_time_field.dart';
import '../widgets/shared/form_action_bar.dart';
import '../widgets/shared/status_message_section.dart';

class StudySessionFormScreen extends StatelessWidget {
  const StudySessionFormScreen({
    super.key,
    this.outsideAvailability = false,
    this.assignmentTitle = 'History essay',
    this.remainingEffortMinutes = 120,
  });

  final bool outsideAvailability;
  final String assignmentTitle;
  final int remainingEffortMinutes;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Study Session Form')),
    body: Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            children: [
              Text(
                assignmentTitle,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text('$remainingEffortMinutes minutes left to book'),
              const SizedBox(height: 8),
              DateTimeField(
                label: 'Date',
                value: DateTime(2026, 12, 2),
                pickerMode: DateTimePickerMode.date,
                onChanged: _ignoreDateChange,
                displayValue: 'Wed, 2 Dec',
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DateTimeField(
                          label: 'Start time',
                          value: DateTime(2026, 12, 2, 16),
                          pickerMode: DateTimePickerMode.time,
                          onChanged: _ignoreDateChange,
                          displayValue: '4:00 PM',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DateTimeField(
                          label: 'End time',
                          value: DateTime(2026, 12, 2, 17),
                          pickerMode: DateTimePickerMode.time,
                          onChanged: _ignoreDateChange,
                          displayValue: '5:00 PM',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (outsideAvailability)
                const StatusMessageSection(
                  title: 'This session is outside your availability.',
                  message: 'Wednesday, 4:00 - 6:00 PM is available.',
                )
              else
                const Text('Available Wednesday, 4:00 - 6:00 PM.'),
            ],
          ),
        ),
        const Divider(height: 1, color: Colors.black),
        Padding(
          padding: const EdgeInsets.all(8),
          child: FormActionBar(
            saveLabel: 'Save session',
            onSave: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Study session save will be connected to local storage.',
                ),
              ),
            ),
            onCancel: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    ),
  );
}

void _ignoreDateChange(DateTime? value) {}
