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
    String label = 'Not Set';
    Color color = Colors.grey;
    Color background = AppColors.pendingTint;

    if (priority == AssignmentPriority.high) {
      label = shortLabel ? 'High' : 'High priority';
      color = AppColors.highPriority;
      background = AppColors.overdueTint;
    } else if (priority == AssignmentPriority.medium) {
      label = shortLabel ? 'Medium' : 'Medium priority';
      color = AppColors.mediumPriority;
      background = AppColors.mediumPriorityTint;
    } else if (priority == AssignmentPriority.low) {
      label = shortLabel ? 'Low' : 'Low priority';
      color = AppColors.lowPriority;
      background = AppColors.completedTint;
    }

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
