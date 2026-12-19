import 'package:flutter/material.dart';

import '../model/assignment.dart';
import '../model/assignment_status.dart';
import '../service/priority_service.dart';
import '../service/subject_store.dart';
import '../utils/date_formatters.dart';
import '../widgets/shared/confirm_delete_dialog.dart';
import '../widgets/shared/priority_badge.dart';
import '../widgets/shared/status_badge.dart';
import 'assignment_form_screen.dart';
import 'study_plan_screen.dart';
import 'study_planning_screen.dart';

class AssignmentDetailsScreen extends StatefulWidget {
  const AssignmentDetailsScreen({
    super.key,
    required this.item,
    required this.subjectStore,
    required this.onUpdate,
    required this.onDelete,
  });

  final Assignment item;
  final SubjectStore subjectStore;
  final Future<void> Function(Assignment assignment) onUpdate;
  final Future<void> Function(int id) onDelete;

  @override
  State<AssignmentDetailsScreen> createState() =>
      _AssignmentDetailsScreenState();
}

class _AssignmentDetailsScreenState extends State<AssignmentDetailsScreen> {
  late Assignment item = widget.item;
  bool _saving = false;

  Future<bool> _persist(Future<void> Function() write) async {
    if (_saving) return false;
    setState(() => _saving = true);
    try {
      await write();
      return mounted && ModalRoute.of(context)?.isCurrent == true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save the change. Please try again.'),
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleStatus() async {
    final status = item.status == AssignmentStatus.pending
        ? AssignmentStatus.completed
        : AssignmentStatus.pending;
    final updated = item.withStatus(status);
    if (await _persist(() => widget.onUpdate(updated)) && mounted) {
      setState(() => item = updated);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ConfirmDeleteDialog(
        title: 'Delete Assignment',
        itemLabel: item.title,
        message: 'Its linked study sessions will also be deleted.',
        confirmLabel: 'Delete',
        onConfirm: () => Navigator.pop(dialogContext, true),
        onCancel: () => Navigator.pop(dialogContext, false),
      ),
    );
    if (confirmed != true || !mounted) return;
    if (await _persist(() => widget.onDelete(item.id)) && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Assignment deleted.')));
      Navigator.of(context).pop();
    }
  }

  Future<void> _edit({bool requiredForPlanning = false}) async {
    final updated = await Navigator.of(context).push<Assignment>(
      MaterialPageRoute<Assignment>(
        builder: (_) => AssignmentFormScreen(
          subjectStore: widget.subjectStore,
          item: item,
          isEditing: true,
          requiredForPlanning: requiredForPlanning,
        ),
      ),
    );
    if (updated == null || !mounted) return;
    if (await _persist(() => widget.onUpdate(updated)) && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _planStudyTime(BuildContext context) async {
    if (item.estimatedEffort == null) {
      await _edit(requiredForPlanning: true);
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
            child: OutlinedButton.icon(
              onPressed: _saving ? null : () => _edit(),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Edit'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                Text(item.title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(item.subject.name),
                const Divider(),
                _detail(
                  context,
                  'Due date',
                  Text(formatDueDate(item.deadline)),
                  Icons.calendar_today_outlined,
                ),
                _detail(
                  context,
                  'Estimated effort',
                  Text(
                    item.estimatedEffort == null
                        ? 'Not set'
                        : '${(item.estimatedEffort! * 60).round()} minutes',
                  ),
                  Icons.schedule_outlined,
                ),
                _detail(
                  context,
                  'Status',
                  StatusBadge(
                    label: isCompleted ? 'Completed' : 'Pending',
                    tone: isCompleted
                        ? StatusTone.completed
                        : StatusTone.neutral,
                  ),
                  Icons.check_circle_outline,
                ),
                _detail(
                  context,
                  'Priority',
                  isCompleted
                      ? const StatusBadge(label: 'None')
                      : PriorityBadge(priority: priority, shortLabel: true),
                  Icons.flag_outlined,
                ),
                if (PriorityService().isOverdue(item))
                  _detail(
                    context,
                    'Overdue',
                    const StatusBadge(
                      label: 'Overdue',
                      tone: StatusTone.overdue,
                    ),
                    Icons.warning_amber_outlined,
                  ),
                const SizedBox(height: 12),
                Text(item.description ?? 'No description added.'),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: _saving || isCompleted
                      ? null
                      : () => _planStudyTime(context),
                  child: const Text('Plan Study Time'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context).push(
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
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : _confirmDelete,
                    child: const Text('Delete'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : _toggleStatus,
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

  Widget _detail(
    BuildContext context,
    String label,
    Widget value,
    IconData icon,
  ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              value,
            ],
          ),
        ),
      ],
    ),
  );
}
