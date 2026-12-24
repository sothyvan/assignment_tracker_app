import 'package:flutter/material.dart';

import '../../app/app_colors.dart';
import 'preview_widgets.dart';

class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
    final narrow = MediaQuery.sizeOf(context).width < 360;
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(12, 6, 12, 12),
      child: DecoratedBox(
        decoration: panelDecoration.copyWith(boxShadow: hardShadow),
        child: ClipRRect(
          borderRadius: panelRadius,
          child: NavigationBar(
            height: 72 + (scale - 1).clamp(0, 2) * 60,
            labelTextStyle: narrow && scale > 1.2
                ? WidgetStatePropertyAll(
                    Theme.of(context).navigationBarTheme.labelTextStyle!
                        .resolve({})!
                        .copyWith(fontSize: (15 / scale).clamp(10, 12)),
                  )
                : null,
            selectedIndex: currentIndex,
            onDestinationSelected: onDestinationSelected,
            animationDuration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 180),
            destinations: [
              NavigationDestination(
                icon: _icon(0, Icons.assignment_outlined),
                label: 'Assignments',
              ),
              NavigationDestination(
                icon: _icon(1, Icons.calendar_month_outlined),
                label: 'Availability',
              ),
              NavigationDestination(
                icon: _icon(2, Icons.menu_book_outlined),
                label: 'Study Plan',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _icon(int index, IconData icon) => Stack(
    clipBehavior: Clip.none,
    alignment: Alignment.center,
    children: [
      if (index == currentIndex)
        const Positioned(child: Marker(width: 56, height: 22)),
      Icon(icon),
    ],
  );
}
