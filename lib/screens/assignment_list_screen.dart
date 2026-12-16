import 'package:flutter/material.dart';

import '../model/assignment.dart';
import '../model/assignment_priority.dart';
import '../model/assignment_status.dart';
import '../service/priority_service.dart';
import '../utils/date_formatters.dart';
import '../widgets/shared/wireframe_add_button.dart';
import 'assignment_details_screen.dart';
import 'assignment_form_screen.dart';

enum AssignmentFilter { all, pending, completed }

class AssignmentListScreen extends StatefulWidget {
  const AssignmentListScreen({
    super.key,
    required this.assignments,
    required this.onAssignmentAdded,
    required this.onAssignmentUpdated,
  });

  final List<Assignment> assignments;
  final Future<void> Function(Assignment assignment) onAssignmentAdded;
  final Future<void> Function(Assignment assignment) onAssignmentUpdated;

  @override
  State<AssignmentListScreen> createState() => _AssignmentListScreenState();
}

class _AssignmentListScreenState extends State<AssignmentListScreen> {
  AssignmentFilter _filter = AssignmentFilter.all;
  final _priorityService = PriorityService();

  Future<void> _openAddForm() async {
    final assignment = await Navigator.of(context).push<Assignment>(
      MaterialPageRoute<Assignment>(
        builder: (_) => const AssignmentFormScreen(),
      ),
    );
    if (assignment == null) return;

    await widget.onAssignmentAdded(assignment);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Assignment saved.')));
  }

  @override
  Widget build(BuildContext context) {
    final assignments = widget.assignments.where((assignment) {
      return switch (_filter) {
        AssignmentFilter.all => true,
        AssignmentFilter.pending =>
          assignment.status == AssignmentStatus.pending,
        AssignmentFilter.completed =>
          assignment.status == AssignmentStatus.completed,
      };
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assignment List'),
        actions: [WireframeAddButton(onPressed: _openAddForm)],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        children: [
          const Text(
            'Saved assignments',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final filter in AssignmentFilter.values)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _FilterButton(
                      label: switch (filter) {
                        AssignmentFilter.all => 'All',
                        AssignmentFilter.pending => 'Pending',
                        AssignmentFilter.completed => 'Completed',
                      },
                      selected: _filter == filter,
                      onTap: () => setState(() => _filter = filter),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (assignments.isEmpty)
            const _EmptyResultsSection()
          else
            for (final assignment in assignments) ...[
              _AssignmentTile(
                assignment: assignment,
                priority: _priorityService.calculatePriority(assignment),
                overdue: _priorityService.isOverdue(assignment),
                onTap: () async {
                  final updated = await Navigator.of(context).push<Assignment>(
                    MaterialPageRoute<Assignment>(
                      builder: (_) => AssignmentDetailsScreen(item: assignment),
                    ),
                  );
                  if (updated != null) {
                    await widget.onAssignmentUpdated(updated);
                  }
                },
              ),
              const SizedBox(height: 5),
            ],
        ],
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
      decoration: BoxDecoration(
        color: selected ? Colors.black : Colors.white,
        border: Border.all(color: Colors.black),
      ),
      child: Text(
        label,
        style: TextStyle(color: selected ? Colors.white : Colors.black),
      ),
    ),
  );
}

class _EmptyResultsSection extends StatelessWidget {
  const _EmptyResultsSection();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 24),
    child: Center(child: Text('No assignments match this filter.')),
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
    final status = assignment.status == AssignmentStatus.completed
        ? 'Completed'
        : 'Pending · ${_priorityLabel(priority)}${overdue ? ' · Overdue' : ''}';

    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      assignment.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${assignment.subject.name} · Due ${formatDueDate(assignment.deadline, includeTime: false)}',
                    ),
                    const SizedBox(height: 12),
                    Text(status),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

String _priorityLabel(AssignmentPriority? priority) => switch (priority) {
  AssignmentPriority.low => 'Low priority',
  AssignmentPriority.medium => 'Medium priority',
  AssignmentPriority.high => 'High priority',
  AssignmentPriority.notSet || null => 'Not Set',
};
