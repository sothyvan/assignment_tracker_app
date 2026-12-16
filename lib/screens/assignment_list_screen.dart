import 'package:flutter/material.dart';

import 'assignment_details_screen.dart';
import 'assignment_form_screen.dart';
import '../widgets/shared/wireframe_add_button.dart';

enum AssignmentFilter { all, pending, completed }

class AssignmentPreview {
  const AssignmentPreview({
    required this.title,
    required this.subject,
    required this.dueDate,
    required this.status,
    required this.priority,
    required this.effortMinutes,
    required this.description,
    this.overdue = false,
  });

  final String title;
  final String subject;
  final String dueDate;
  final String status;
  final String priority;
  final int effortMinutes;
  final String description;
  final bool overdue;

  bool get completed => status == 'Completed';
}

const wireframeAssignments = [
  AssignmentPreview(
    title: 'History essay',
    subject: 'History',
    dueDate: 'Fri, 4 Dec at 5:00 PM',
    status: 'Pending',
    priority: 'Medium',
    effortMinutes: 120,
    description: 'Compare two primary sources.',
  ),
  AssignmentPreview(
    title: 'Lab reflection',
    subject: 'Biology',
    dueDate: 'Tue, 1 Dec',
    status: 'Pending',
    priority: 'High',
    effortMinutes: 60,
    description: 'Summarize the lab results.',
    overdue: true,
  ),
  AssignmentPreview(
    title: 'Statistics quiz',
    subject: 'Statistics',
    dueDate: 'Thu, 3 Dec',
    status: 'Completed',
    priority: 'None',
    effortMinutes: 45,
    description: 'Chapter 4 practice quiz.',
  ),
];

class AssignmentListScreen extends StatefulWidget {
  const AssignmentListScreen({super.key});

  @override
  State<AssignmentListScreen> createState() => _AssignmentListScreenState();
}

class _AssignmentListScreenState extends State<AssignmentListScreen> {
  AssignmentFilter _filter = AssignmentFilter.all;

  @override
  Widget build(BuildContext context) {
    final assignments = wireframeAssignments.where((assignment) {
      return switch (_filter) {
        AssignmentFilter.all => true,
        AssignmentFilter.pending => !assignment.completed,
        AssignmentFilter.completed => assignment.completed,
      };
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assignment List'),
        actions: [
          WireframeAddButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const AssignmentFormScreen(),
              ),
            ),
          ),
        ],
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
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AssignmentDetailsScreen(item: assignment),
                  ),
                ),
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
  const _AssignmentTile({required this.assignment, required this.onTap});

  final AssignmentPreview assignment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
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
                  const SizedBox(height: 6),
                  Text(
                    '${assignment.subject} · Due ${assignment.dueDate.split(' at ').first}',
                  ),
                  const SizedBox(height: 6),
                  Text(
                    assignment.completed
                        ? 'Completed'
                        : 'Pending · ${assignment.priority} priority${assignment.overdue ? ' · Overdue' : ''}',
                  ),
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
