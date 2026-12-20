import 'package:flutter/material.dart';

import '../model/assignment_status.dart';
import '../model/study_session.dart';
import '../service/assignment_store.dart';
import '../service/availability_store.dart';
import '../service/study_planning_service.dart';
import '../utils/date_formatters.dart';
import '../widgets/shared/confirm_delete_dialog.dart';
import 'study_session_form_screen.dart';

class StudyPlanScreen extends StatefulWidget {
  const StudyPlanScreen({
    super.key,
    required this.store,
    required this.availabilityStore,
    required this.onChanged,
    this.assignmentId,
  });

  final AssignmentStore store;
  final AvailabilityStore availabilityStore;
  final VoidCallback onChanged;
  final int? assignmentId;

  @override
  State<StudyPlanScreen> createState() => _StudyPlanScreenState();
}

class _StudyPlanScreenState extends State<StudyPlanScreen> {
  bool _busy = false;

  Future<void> _edit(StudySession session) async {
    if (_busy) return;
    final assignment = session.assignment;
    if (assignment.status == AssignmentStatus.completed) {
      _showMessage('Booking unavailable for completed work.');
      return;
    }
    if ((assignment.estimatedEffort ?? 0) <= 0) {
      _showMessage('Enter estimated effort for this assignment first.');
      return;
    }

    // Release this session temporarily when calculating its replacement.
    final otherSessions = widget.store.sessions
        .where(
          (saved) =>
              saved.id != session.id || saved.assignment.id != assignment.id,
        )
        .toList();
    final capacity = StudyplanningService().calculateCapacity(
      assignment: assignment,
      availabilityBlocks: widget.availabilityStore.blocks,
      existingSessions: otherSessions,
    );
    if (capacity.remainingMinutes == 0) {
      _showMessage('All estimated study time is booked in other sessions.');
      return;
    }
    if (capacity.freeMinutes == 0) {
      _showMessage('No free time is available before the deadline.');
      return;
    }
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => StudySessionFormScreen(
          assignment: assignment,
          initialSession: session,
          capacity: capacity,
          onBook: (updated) => widget.store.updateSession(
            updated,
            widget.availabilityStore.blocks,
          ),
        ),
      ),
    );
    if (saved == true && mounted) {
      _refresh();
      _showMessage('Study session updated.');
    }
  }

  Future<void> _delete(StudySession session) async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ConfirmDeleteDialog(
        title: 'Delete Study Session',
        itemLabel:
            '${session.assignment.title}\n'
            '${formatDueDate(session.startDateTime, includeTime: false)}, '
            '${formatTimeRange(context, session.startDateTime, session.endDateTime)}',
        message: 'This session will be removed from your study plan.',
        confirmLabel: 'Delete',
        onConfirm: () => Navigator.pop(dialogContext, true),
        onCancel: () => Navigator.pop(dialogContext, false),
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.store.deleteSession(session);
      if (mounted) {
        _refresh();
        _showMessage('Study session deleted.');
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Could not delete the session. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _refresh() {
    setState(() {});
    widget.onChanged();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final ordered =
        widget.store.sessions
            .where(
              (session) =>
                  widget.assignmentId == null ||
                  session.assignment.id == widget.assignmentId,
            )
            .toList()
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
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  OutlinedButton(
                                    onPressed: _busy
                                        ? null
                                        : () => _edit(session),
                                    child: const Text('Edit'),
                                  ),
                                  OutlinedButton(
                                    onPressed: _busy
                                        ? null
                                        : () => _delete(session),
                                    child: const Text('Delete'),
                                  ),
                                ],
                              ),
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
