import 'package:flutter/material.dart';

import '../../app/app_colors.dart';

class WireframeAddButton extends StatelessWidget {
  const WireframeAddButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 7, bottom: 7, right: 16),
    child: Center(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          boxShadow: hardShadow,
        ),
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            backgroundColor: AppColors.yellow,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            minimumSize: const Size(76, 48),
          ),
          onPressed: onPressed,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add'),
        ),
      ),
    ),
  );
}
