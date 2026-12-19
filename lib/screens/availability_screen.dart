import 'package:flutter/material.dart';

import '../widgets/shared/confirm_delete_dialog.dart';
import '../widgets/shared/wireframe_add_button.dart';
import 'availability_form_screen.dart';

class AvailabilityScreen extends StatelessWidget {
  const AvailabilityScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Weekly Availability'),
      actions: [
        WireframeAddButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const AvailabilityFormScreen(),
            ),
          ),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: const [
        _AvailabilityDay(day: 'Wednesday', blocks: ['4:00-6:00 PM']),
        _AvailabilityDay(day: 'Friday', blocks: ['1:30-2:30 PM']),
        _AvailabilityDay(day: 'Saturday', blocks: []),
      ],
    ),
  );
}

class _AvailabilityDay extends StatelessWidget {
  const _AvailabilityDay({required this.day, required this.blocks});

  final String day;
  final List<String> blocks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(day, style: Theme.of(context).textTheme.titleMedium),
        ),
        if (blocks.isEmpty)
          const Text('No availability blocks')
        else
          for (final block in blocks)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.schedule_outlined, size: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text(block)),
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
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const AvailabilityFormScreen(
                                  isEditing: true,
                                ),
                              ),
                            ),
                            child: const Text('Edit'),
                          ),
                          OutlinedButton(
                            style: _availabilityActionStyle,
                            onPressed: () => showDialog<void>(
                              context: context,
                              builder: (dialogContext) => ConfirmDeleteDialog(
                                title: 'Delete Availability Block',
                                itemLabel: '$day, $block',
                                message: 'This block will be removed from your weekly availability.',
                                confirmLabel: 'Delete',
                                onConfirm: () => Navigator.pop(dialogContext),
                                onCancel: () => Navigator.pop(dialogContext),
                              ),
                            ),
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
