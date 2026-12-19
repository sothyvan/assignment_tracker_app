import 'package:flutter/material.dart';

import '../app/app_colors.dart';
import 'study_session_form_screen.dart';

class StudyPlanningScreen extends StatelessWidget {
  const StudyPlanningScreen({
    super.key,
    this.enoughTime = true,
    this.assignmentTitle = 'History essay',
    this.dueDate = 'Due Fri, 4 Dec at 5:00 PM',
    this.effortMinutes = 120,
  });

  final bool enoughTime;
  final String assignmentTitle;
  final String dueDate;
  final int effortMinutes;

  @override
  Widget build(BuildContext context) {
    final freeMinutes = enoughTime ? 180 : 60;
    return Scaffold(
      appBar: AppBar(title: const Text('Study Planning')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                Text(
                  assignmentTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(dueDate),
                const Divider(),
                _measure('Remaining study time', '$effortMinutes min'),
                _measure('Free before the deadline', '$freeMinutes min'),
                const SizedBox(height: 7),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: enoughTime
                        ? AppColors.completedTint
                        : AppColors.overdueTint,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        enoughTime
                            ? Icons.check_circle_outline
                            : Icons.warning_amber_outlined,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          enoughTime
                              ? 'Your remaining study time fits. You have ${freeMinutes - effortMinutes} extra minutes available.'
                              : 'You are ${effortMinutes - freeMinutes} minutes short. You can still book time that fits.',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(8),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => StudySessionFormScreen(
                      outsideAvailability: !enoughTime,
                      assignmentTitle: assignmentTitle,
                      remainingEffortMinutes: effortMinutes,
                    ),
                  ),
                ),
                child: const Text('Book a session'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _measure(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(value),
      ],
    ),
  );
}
