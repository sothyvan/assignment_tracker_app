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
    final (name, color, background) = switch (priority) {
      AssignmentPriority.low => (
        'Low',
        AppColors.lowPriority,
        AppColors.completedTint,
      ),
      AssignmentPriority.medium => (
        'Medium',
        AppColors.mediumPriority,
        AppColors.mediumPriorityTint,
      ),
      AssignmentPriority.high => (
        'High',
        AppColors.highPriority,
        AppColors.overdueTint,
      ),
      AssignmentPriority.notSet ||
      null => ('Not Set', Colors.grey, AppColors.pendingTint),
    };
    final label =
        shortLabel || priority == null || priority == AssignmentPriority.notSet
        ? name
        : '$name priority';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 10, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: Colors.black, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
