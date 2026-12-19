import 'package:flutter/material.dart';

class FormActionBar extends StatelessWidget {
  const FormActionBar({
    super.key,
    required this.saveLabel,
    required this.onSave,
    required this.onCancel,
  });

  final String saveLabel;
  final VoidCallback? onSave;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: OutlinedButton(onPressed: onCancel, child: const Text('Cancel')),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: FilledButton(onPressed: onSave, child: Text(saveLabel)),
      ),
    ],
  );
}
