import 'package:flutter/material.dart';

class WireframeAddButton extends StatelessWidget {
  const WireframeAddButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 7, bottom: 7, right: 8),
    child: OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.add, size: 18),
      label: const Text('Add'),
    ),
  );
}
