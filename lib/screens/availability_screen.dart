import 'package:flutter/material.dart';

import '../model/availability_block.dart';
import '../service/availability_store.dart';
import '../widgets/shared/confirm_delete_dialog.dart';
import '../widgets/shared/wireframe_add_button.dart';
import 'availability_form_screen.dart';

class AvailabilityScreen extends StatefulWidget {
  const AvailabilityScreen({super.key, required this.store});

  final AvailabilityStore store;

  @override
  State<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends State<AvailabilityScreen> {
  void _openForm([AvailabilityBlock? block]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AvailabilityFormScreen(
          block: block,
          onSave: (day, start, end) async {
            await widget.store.save(
              id: block?.id,
              day: day,
              start: start,
              end: end,
            );
            if (mounted) setState(() {});
          },
        ),
      ),
    );
  }

  Future<void> _delete(AvailabilityBlock block) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ConfirmDeleteDialog(
        title: 'Delete Availability Block',
        itemLabel: '${block.dayOfWeek.label}, ${_timeRange(context, block)}',
        message: 'This block will be removed from your weekly availability.',
        confirmLabel: 'Delete',
        onConfirm: () => Navigator.pop(dialogContext, true),
        onCancel: () => Navigator.pop(dialogContext, false),
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.store.delete(block.id);
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not delete the block. Please try again.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Weekly Availability'),
      actions: [WireframeAddButton(onPressed: () => _openForm())],
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        for (final day in Weekday.values)
          _AvailabilityDay(
            day: day,
            blocks: widget.store.blocksFor(day),
            onEdit: _openForm,
            onDelete: _delete,
          ),
      ],
    ),
  );
}

class _AvailabilityDay extends StatelessWidget {
  const _AvailabilityDay({
    required this.day,
    required this.blocks,
    required this.onEdit,
    required this.onDelete,
  });

  final Weekday day;
  final List<AvailabilityBlock> blocks;
  final ValueChanged<AvailabilityBlock> onEdit;
  final ValueChanged<AvailabilityBlock> onDelete;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            day.label,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (blocks.isEmpty)
          const Text('No availability blocks')
        else
          for (final block in blocks)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.schedule_outlined, size: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_timeRange(context, block))),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          OutlinedButton(
                            style: _availabilityActionStyle,
                            onPressed: () => onEdit(block),
                            child: const Text('Edit'),
                          ),
                          OutlinedButton(
                            style: _availabilityActionStyle,
                            onPressed: () => onDelete(block),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    ),
  );
}

const _availabilityActionStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size(76, 44)),
  padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
);

String _timeRange(BuildContext context, AvailabilityBlock block) {
  String format(Duration time) => TimeOfDay(
    hour: time.inHours,
    minute: time.inMinutes.remainder(60),
  ).format(context);
  return '${format(block.startTime)}–${format(block.endTime)}';
}
