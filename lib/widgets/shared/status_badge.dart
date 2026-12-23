import 'package:flutter/material.dart';

import '../../app/app_colors.dart';

enum StatusTone { neutral, completed, overdue }

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.tone = StatusTone.neutral,
  });

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final background = switch (tone) {
      StatusTone.neutral => AppColors.pendingTint,
      StatusTone.completed => AppColors.completedTint,
      StatusTone.overdue => AppColors.overdueTint,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: Colors.black, fontWeight: FontWeight.w600),
      ),
    );
  }
}
