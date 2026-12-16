import 'package:flutter/material.dart';

class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  static const _destinations = ['Assignments', 'Availability', 'Study Plan'];

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: Colors.black, width: 1)),
    ),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            for (var index = 0; index < _destinations.length; index++)
              Expanded(
                child: _DestinationButton(
                  label: _destinations[index],
                  selected: index == currentIndex,
                  onTap: () => onDestinationSelected(index),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _DestinationButton extends StatelessWidget {
  const _DestinationButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(label, style: const TextStyle(color: Colors.black, fontSize: 12)),
        Container(
          margin: const EdgeInsets.only(top: 2),
          width: 42,
          height: 1,
          color: selected ? Colors.black : Colors.transparent,
        ),
      ],
    ),
  );
}
