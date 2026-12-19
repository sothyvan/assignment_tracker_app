import 'package:flutter/material.dart';

class StudyPlanScreen extends StatelessWidget {
  const StudyPlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Study Plan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const SizedBox(height: 8),
          const _StudyDay(
            date: 'Wed, 2 Dec',
            sessions: ['History essay', '4:00-5:00 PM'],
          ),
          const _StudyDay(
            date: 'Fri, 4 Dec',
            sessions: ['Lab notebook', '1:30-2:30 PM'],
          ),
        ],
      ),
    );
  }
}

class _StudyDay extends StatelessWidget {
  const _StudyDay({required this.date, required this.sessions});
  final String date;
  final List<String> sessions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(date, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sessions[0],
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.schedule_outlined, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(sessions[1])),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
