import 'package:flutter/material.dart';

import '../model/study_session.dart';
import '../utils/date_formatters.dart';

class StudyPlanScreen extends StatelessWidget {
  const StudyPlanScreen({super.key, required this.sessions});

  final List<StudySession> sessions;

  @override
  Widget build(BuildContext context) {
    final ordered = [...sessions]
      ..sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
    final days = <DateTime, List<StudySession>>{};
    for (final session in ordered) {
      final date = DateUtils.dateOnly(session.startDateTime);
      (days[date] ??= []).add(session);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Study Plan')),
      body: days.isEmpty
          ? const Center(child: Text('No saved study sessions.'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                for (final day in days.entries) ...[
                  Text(
                    formatDueDate(day.key, includeTime: false),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (final session in day.value)
                    Card(
                      margin: const EdgeInsets.only(top: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              session.assignment.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.schedule_outlined, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    formatTimeRange(
                                      context,
                                      session.startDateTime,
                                      session.endDateTime,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                ],
              ],
            ),
    );
  }
}
