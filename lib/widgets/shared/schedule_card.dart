import 'package:flutter/material.dart';

import 'preview_widgets.dart';

class ScheduleCard extends StatelessWidget {
  const ScheduleCard({
    super.key,
    required this.timeRange,
    required this.onEdit,
    required this.onDelete,
    this.title,
  });

  final String timeRange;
  final String? title;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  static const _availabilityActionStyle = ButtonStyle(
    minimumSize: WidgetStatePropertyAll(Size(76, 44)),
    padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
  );

  @override
  Widget build(BuildContext context) {
    final isAvailability = title == null;
    final actionStyle = isAvailability ? _availabilityActionStyle : null;
    return PanelCard(
      margin: isAvailability
          ? const EdgeInsets.only(bottom: 12)
          : const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Text(title!, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                const Icon(Icons.schedule_outlined, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(timeRange)),
              ],
            ),
            SizedBox(height: isAvailability ? 4 : 8),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  OutlinedButton(
                    style: actionStyle,
                    onPressed: onEdit,
                    child: const Text('Edit'),
                  ),
                  OutlinedButton(
                    style: actionStyle,
                    onPressed: onDelete,
                    child: const Text('Delete'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
