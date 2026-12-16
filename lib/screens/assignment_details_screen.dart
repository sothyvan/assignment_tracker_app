import 'package:flutter/material.dart';

import '../widgets/shared/confirm_delete_dialog.dart';
import 'assignment_list_screen.dart';
import 'study_plan_screen.dart';
import 'study_planning_screen.dart';
import 'assignment_form_screen.dart';

class AssignmentDetailsScreen extends StatelessWidget {
  const AssignmentDetailsScreen({super.key, required this.item});

  final AssignmentPreview item;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Assignment Details'),
      actions: [
        Padding(
          padding: const EdgeInsets.only(top: 7, bottom: 7, right: 8),
          child: OutlinedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    AssignmentFormScreen(item: item, isEditing: true),
              ),
            ),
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
              Text(item.subject),
              const Divider(color: Colors.black),
              _detail('Due date', item.dueDate),
              _detail('Estimated effort', '${item.effortMinutes} minutes'),
              _detail('Status', item.status),
              _detail('Priority', item.completed ? 'None' : item.priority),
              if (item.overdue && !item.completed)
                _detail('Overdue', 'Overdue'),
              const SizedBox(height: 8),
              Text(item.description),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: item.completed
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => item.effortMinutes <= 0
                              ? AssignmentFormScreen(
                                  item: item,
                                  isEditing: true,
                                  requiredForPlanning: true,
                                )
                              : StudyPlanningScreen(
                                  enoughTime: !item.overdue,
                                  assignmentTitle: item.title,
                                  dueDate: item.dueDate,
                                  effortMinutes: item.effortMinutes,
                                ),
                        ),
                      ),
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
              if (item.completed)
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
                    item.completed ? 'Reopen as Pending' : 'Mark Completed',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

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
