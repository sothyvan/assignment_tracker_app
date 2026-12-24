import 'package:flutter/material.dart';

import '../../app/app_colors.dart';
import '../../model/assignment_priority.dart';

class PriorityBadge extends StatelessWidget {
  const PriorityBadge({
    super.key,
    required this.priority,
    this.shortLabel = false,
  });

  final AssignmentPriority? priority;
  final bool shortLabel;

  @override
  Widget build(BuildContext context) {
    final (label, background) = switch (priority) {
      AssignmentPriority.high => (
        shortLabel ? 'High' : 'High priority',
        AppColors.highPriority,
      ),
      AssignmentPriority.medium => (
        shortLabel ? 'Medium' : 'Medium priority',
        AppColors.mediumPriority,
      ),
      AssignmentPriority.low => (
        shortLabel ? 'Low' : 'Low priority',
        AppColors.lowPriority,
      ),
      AssignmentPriority.notSet || null => ('Not Set', AppColors.notSet),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: AppColors.ink),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.circle, size: 8, color: AppColors.ink),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
