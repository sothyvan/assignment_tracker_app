import 'package:flutter/material.dart';

import '../model/assignment.dart';
import '../model/assignment_priority.dart';
import '../model/assignment_status.dart';
import '../service/priority_service.dart';
import '../utils/date_formatters.dart';
import '../widgets/shared/confirm_delete_dialog.dart';
import 'assignment_form_screen.dart';
import 'study_plan_screen.dart';
import 'study_planning_screen.dart';

class AssignmentDetailsScreen extends StatelessWidget {
  const AssignmentDetailsScreen({super.key, required this.item});

  final Assignment item;

  Future<void> _edit(BuildContext context) async {
    final updated = await Navigator.of(context).push<Assignment>(
      MaterialPageRoute<Assignment>(
        builder: (_) => AssignmentFormScreen(item: item, isEditing: true),
      ),
    );
    if (updated != null && context.mounted) {
      Navigator.of(context).pop(updated);
    }
  }

  Future<void> _planStudyTime(BuildContext context) async {
    if (item.estimatedEffort == null) {
      final updated = await Navigator.of(context).push<Assignment>(
        MaterialPageRoute<Assignment>(
          builder: (_) => AssignmentFormScreen(
            item: item,
            isEditing: true,
            requiredForPlanning: true,
          ),
        ),
      );
      if (updated != null && context.mounted) {
        Navigator.of(context).pop(updated);
      }
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudyPlanningScreen(
          enoughTime: !PriorityService().isOverdue(item),
          assignmentTitle: item.title,
          dueDate: 'Due ${formatDueDate(item.deadline)}',
          effortMinutes: (item.estimatedEffort! * 60).round(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final priority = PriorityService().calculatePriority(item);
    final isCompleted = item.status == AssignmentStatus.completed;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assignment Details'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(top: 7, bottom: 7, right: 8),
            child: OutlinedButton(
              onPressed: () => _edit(context),
              child: const Text('Edit'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(item.subject.name),
                const Divider(color: Colors.black),
                _detail('Due date', formatDueDate(item.deadline)),
                _detail(
                  'Estimated effort',
                  item.estimatedEffort == null
                      ? 'Not set'
                      : '${(item.estimatedEffort! * 60).round()} minutes',
                ),
                _detail('Status', isCompleted ? 'Completed' : 'Pending'),
                _detail(
                  'Priority',
                  isCompleted ? 'None' : _priorityLabel(priority),
                ),
                if (PriorityService().isOverdue(item))
                  _detail('Overdue', 'Overdue'),
                const SizedBox(height: 8),
                Text(item.description ?? 'No description added.'),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: isCompleted ? null : () => _planStudyTime(context),
                  child: const Text('Plan Study Time'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const StudyPlanScreen(),
                    ),
                  ),
                  child: const Text('View saved sessions'),
                ),
                if (isCompleted)
                  const Text('Booking unavailable for completed work.'),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.black),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (dialogContext) => ConfirmDeleteDialog(
                        title: 'Delete Assignment',
                        itemLabel: item.title,
                        message:
                            'Its linked study sessions will also be deleted.',
                        confirmLabel: 'Delete',
                        onConfirm: () => Navigator.pop(dialogContext),
                        onCancel: () => Navigator.pop(dialogContext),
                      ),
                    ),
                    child: const Text('Delete'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {},
                    child: Text(
                      isCompleted ? 'Reopen as Pending' : 'Mark Completed',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detail(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(value),
      ],
    ),
  );
}

String _priorityLabel(AssignmentPriority? priority) => switch (priority) {
  AssignmentPriority.low => 'Low',
  AssignmentPriority.medium => 'Medium',
  AssignmentPriority.high => 'High',
  AssignmentPriority.notSet || null => 'Not Set',
};
