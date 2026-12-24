import 'package:flutter/material.dart';

import '../app/app_colors.dart';
import '../model/assignment.dart';
import '../model/assignment_priority.dart';
import '../model/assignment_status.dart';
import '../service/priority_service.dart';
import '../service/subject_store.dart';
import '../utils/date_formatters.dart';
import '../widgets/shared/preview_widgets.dart';
import '../widgets/shared/priority_badge.dart';
import '../widgets/shared/priority_clock.dart';
import '../widgets/shared/status_badge.dart';
import '../widgets/shared/wireframe_add_button.dart';
import 'assignment_details_screen.dart';
import 'assignment_form_screen.dart';

enum AssignmentFilter { all, pending, completed }

int _priorityRank(AssignmentPriority? priority) => switch (priority) {
  AssignmentPriority.high => 0,
  AssignmentPriority.medium => 1,
  AssignmentPriority.low => 2,
  AssignmentPriority.notSet => 3,
  null => 4, // Completed assignments come last.
};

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

  bool _matchesFilter(Assignment assignment) => switch (_filter) {
    AssignmentFilter.all => true,
    AssignmentFilter.pending => assignment.status == AssignmentStatus.pending,
    AssignmentFilter.completed =>
      assignment.status == AssignmentStatus.completed,
  };

  @override
  Widget build(BuildContext context) => PriorityClock(builder: _buildScreen);

  Widget _buildScreen(BuildContext context) {
    final now = DateTime.now();
    final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
    final assignments = widget.assignments.where(_matchesFilter).toList();
    final priorities = <Assignment, AssignmentPriority?>{};
    for (final assignment in assignments) {
      priorities[assignment] = _priorityService.calculatePriority(
        assignment,
        now: now,
      );
    }
    assignments.sort((a, b) {
      final byPriority = _priorityRank(priorities[a])
          .compareTo(_priorityRank(priorities[b]));
      if (byPriority != 0) return byPriority;
      final byDeadline = a.deadline.compareTo(b.deadline);
      return byDeadline != 0 ? byDeadline : a.id.compareTo(b.id);
    });

    return Scaffold(
      appBar: pageHeader(
        context,
        'Assignment List',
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
              side: const WidgetStatePropertyAll(outline),
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              backgroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? AppColors.yellow
                    : AppColors.ivory,
              ),
              foregroundColor: const WidgetStatePropertyAll(AppColors.ink),
              textStyle: WidgetStatePropertyAll(
                Theme.of(context).textTheme.labelLarge!.copyWith(
                  fontSize: MediaQuery.sizeOf(context).width < 360
                      ? (15 / scale).clamp(10, 13)
                      : 13,
                  fontWeight: FontWeight.w600,
                ),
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
              const SizedBox(height: 14),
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
  Widget build(BuildContext context) {
    final isCompleted = assignment.status == AssignmentStatus.completed;
    final theme = Theme.of(context);

    return PanelCard(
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
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
