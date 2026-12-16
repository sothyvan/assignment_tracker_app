import 'package:flutter/material.dart';

class StudyPlanScreen extends StatelessWidget {
  const StudyPlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Study Plan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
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
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(date, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(border: Border.all(color: Colors.black)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sessions[0],
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(sessions[1]),
            ],
          ),
        ),
      ],
    ),
  );
}
