import 'package:flutter/material.dart';

import '../app/app_colors.dart';
import '../model/assignment.dart';
import '../model/availability_block.dart';
import '../model/study_session.dart';
import '../service/study_planning_service.dart';
import '../utils/date_formatters.dart';
import 'study_session_form_screen.dart';

class StudyPlanningScreen extends StatefulWidget {
  const StudyPlanningScreen({
    super.key,
    required this.assignment,
    required this.blocks,
    required this.sessions,
    required this.onBook,
    required this.onBooked,
  });

  final Assignment assignment;
  final List<AvailabilityBlock> blocks;
  final List<StudySession> sessions;
  final Future<void> Function(StudySession) onBook;
  final VoidCallback onBooked;

  @override
  State<StudyPlanningScreen> createState() => _StudyPlanningScreenState();
}

class _StudyPlanningScreenState extends State<StudyPlanningScreen> {
  StudyCapacity _capacity() => StudyPlanningService().calculateCapacity(
    assignment: widget.assignment,
    availabilityBlocks: widget.blocks,
    existingSessions: widget.sessions,
  );

  Future<void> _openBooking() async {
    final capacity = _capacity();
    if (capacity.windows.isEmpty || capacity.remainingMinutes == 0) {
      setState(() {});
      return;
    }
    final booked = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => StudySessionFormScreen(
          assignment: widget.assignment,
          capacity: capacity,
          onBook: widget.onBook,
        ),
      ),
    );
    if (!mounted) return;
    if (booked == true) {
      widget.onBooked();
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final capacity = _capacity();
    final freeMinutes = capacity.freeMinutes;
    final effortMinutes = capacity.remainingMinutes;
    final enoughTime = freeMinutes >= effortMinutes;
    String message;
    if (effortMinutes == 0) {
      message = 'All estimated study time is booked.';
    } else if (enoughTime) {
      message =
          'Your remaining study time fits. You have ${freeMinutes - effortMinutes} extra minutes available.';
    } else if (freeMinutes == 0) {
      message =
          'You are $effortMinutes minutes short. No free time is available before the deadline.';
    } else {
      message =
          'You are ${effortMinutes - freeMinutes} minutes short. You can still book time that fits.';
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Study Planning')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                Text(
                  widget.assignment.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text('Due ${formatDueDate(widget.assignment.deadline)}'),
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
                      Expanded(child: Text(message)),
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
                onPressed: freeMinutes > 0 && effortMinutes > 0
                    ? _openBooking
                    : null,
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
