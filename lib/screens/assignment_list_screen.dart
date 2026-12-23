import 'package:flutter/material.dart';

import '../model/assignment.dart';
import '../model/assignment_priority.dart';
import '../model/assignment_status.dart';
import '../service/priority_service.dart';
import '../service/subject_store.dart';
import '../utils/date_formatters.dart';
import '../widgets/shared/priority_badge.dart';
import '../widgets/shared/priority_clock.dart';
import '../widgets/shared/status_badge.dart';
import '../widgets/shared/wireframe_add_button.dart';
import 'assignment_details_screen.dart';
import 'assignment_form_screen.dart';

enum AssignmentFilter { all, pending, completed }

int _priorityRank(AssignmentPriority? priority) {
  if (priority == AssignmentPriority.high) return 0;
  if (priority == AssignmentPriority.medium) return 1;
  if (priority == AssignmentPriority.low) return 2;
  if (priority == AssignmentPriority.notSet) return 3;
  return 4; // Completed assignments come last.
}

class AssignmentListScreen extends StatefulWidget {
  const AssignmentListScreen({
    super.key,
    required this.assignments,
    required this.subjectStore,
    required this.onAssignmentAdded,
    required this.onAssignmentUpdated,
    required this.onAssignmentDeleted,
    required this.onPlan,
    required this.onViewSessions,
  });

  final List<Assignment> assignments;
  final SubjectStore subjectStore;
  final Future<void> Function(Assignment assignment) onAssignmentAdded;
  final Future<void> Function(Assignment assignment) onAssignmentUpdated;
  final Future<void> Function(int id) onAssignmentDeleted;
  final ValueChanged<Assignment> onPlan;
  final ValueChanged<Assignment> onViewSessions;

  @override
  State<AssignmentListScreen> createState() => _AssignmentListScreenState();
}

class _AssignmentListScreenState extends State<AssignmentListScreen> {
  AssignmentFilter _filter = AssignmentFilter.all;
  final _priorityService = PriorityService();

  Future<void> _openAddForm() async {
    final assignment = await Navigator.of(context).push<Assignment>(
      MaterialPageRoute<Assignment>(
        builder: (_) => AssignmentFormScreen(
          subjectStore: widget.subjectStore,
          onSave: widget.onAssignmentAdded,
        ),
      ),
    );
    if (assignment == null || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Assignment saved.')));
  }

  bool _matchesFilter(Assignment assignment) {
    if (_filter == AssignmentFilter.pending) {
      return assignment.status == AssignmentStatus.pending;
    }
    if (_filter == AssignmentFilter.completed) {
      return assignment.status == AssignmentStatus.completed;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) => PriorityClock(builder: _buildScreen);

  Widget _buildScreen(BuildContext context) {
    final now = DateTime.now();
    final assignments = <Assignment>[];
    final priorities = <Assignment, AssignmentPriority?>{};
    for (final assignment in widget.assignments) {
      if (_matchesFilter(assignment)) {
        assignments.add(assignment);
        priorities[assignment] = _priorityService.calculatePriority(
          assignment,
          now: now,
        );
      }
    }
    assignments.sort((a, b) {
      final byPriority = _priorityRank(priorities[a])
          .compareTo(_priorityRank(priorities[b]));
      if (byPriority != 0) return byPriority;
      final byDeadline = a.deadline.compareTo(b.deadline);
      return byDeadline != 0 ? byDeadline : a.id.compareTo(b.id);
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assignment List'),
        actions: [WireframeAddButton(onPressed: _openAddForm)],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        children: [
          Text(
            'Saved assignments',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          SegmentedButton<AssignmentFilter>(
            expandedInsets: EdgeInsets.zero,
            showSelectedIcon: false,
            selected: {_filter},
            onSelectionChanged: (selection) =>
                setState(() => _filter = selection.single),
            style: ButtonStyle(
              minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              ),
              side: const WidgetStatePropertyAll(
                BorderSide(color: Colors.black),
              ),
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              backgroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? Colors.black
                    : Colors.white,
              ),
              foregroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? Colors.white
                    : Colors.black,
              ),
              animationDuration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 150),
            ),
            segments: const [
              ButtonSegment(value: AssignmentFilter.all, label: Text('All')),
              ButtonSegment(
                value: AssignmentFilter.pending,
                label: Text('Pending'),
              ),
              ButtonSegment(
                value: AssignmentFilter.completed,
                label: Text('Completed'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (assignments.isEmpty)
            _EmptyResultsSection(isEmpty: widget.assignments.isEmpty)
          else
            for (final assignment in assignments) ...[
              _AssignmentTile(
                assignment: assignment,
                priority: priorities[assignment],
                overdue: _priorityService.isOverdue(assignment, now: now),
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => AssignmentDetailsScreen(
                      subjectStore: widget.subjectStore,
                      item: assignment,
                      onUpdate: widget.onAssignmentUpdated,
                      onDelete: widget.onAssignmentDeleted,
                      onPlan: widget.onPlan,
                      onViewSessions: widget.onViewSessions,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _EmptyResultsSection extends StatelessWidget {
  const _EmptyResultsSection({required this.isEmpty});

  final bool isEmpty;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
    child: Column(
      children: [
        Icon(
          Icons.assignment_outlined,
          size: 36,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 12),
        Text(
          isEmpty
              ? 'No assignments yet. Tap Add to get started.'
              : 'No assignments match this filter.',
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

class _AssignmentTile extends StatelessWidget {
  const _AssignmentTile({
    required this.assignment,
    required this.priority,
    required this.overdue,
    required this.onTap,
  });

  final Assignment assignment;
  final AssignmentPriority? priority;
  final bool overdue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PriorityClock(builder: _buildScreen);

  Widget _buildScreen(BuildContext context) {
    final isCompleted = assignment.status == AssignmentStatus.completed;
    final theme = Theme.of(context);

    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(assignment.title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 12),
                    Text(
                      assignment.subject.name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 16,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Due ${formatDueDate(assignment.deadline, includeTime: false)}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (isCompleted)
                          const StatusBadge(
                            label: 'Completed',
                            tone: StatusTone.completed,
                          )
                        else ...[
                          const StatusBadge(label: 'Pending'),
                          PriorityBadge(priority: priority),
                          if (overdue)
                            const StatusBadge(
                              label: 'Overdue',
                              tone: StatusTone.overdue,
                            ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
