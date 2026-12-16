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
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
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
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Text(day, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        if (blocks.isEmpty)
          const Text('No availability blocks')
        else
          for (final block in blocks)
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.black),
              ),
              padding: const EdgeInsets.fromLTRB(8, 5, 6, 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(block),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        style: _availabilityActionStyle,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                const AvailabilityFormScreen(isEditing: true),
                          ),
                        ),
                        child: const Text('Edit'),
                      ),
                      const SizedBox(width: 4),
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
                ],
              ),
            ),
      ],
    ),
  );
}

const _availabilityActionStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size(76, 28)),
  padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8)),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  visualDensity: VisualDensity.compact,
);
