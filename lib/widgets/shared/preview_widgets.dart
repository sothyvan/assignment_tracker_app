import 'package:flutter/material.dart';

import '../../app/app_colors.dart';

class PanelCard extends StatelessWidget {
  const PanelCard({
    super.key,
    required this.child,
    this.margin = EdgeInsets.zero,
  });
  final Widget child;
  final EdgeInsetsGeometry margin;
  @override
  Widget build(BuildContext context) => Padding(
    padding: margin,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: panelRadius,
        boxShadow: hardShadow,
      ),
      child: Card(child: child),
    ),
  );
}

class GroupHeading extends StatelessWidget {
  const GroupHeading(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Stack(
      children: [
        const PositionedDirectional(
          start: 0,
          bottom: 1,
          child: Marker(width: 68, height: 9),
        ),
        Text(label, style: Theme.of(context).textTheme.titleMedium),
      ],
    ),
  );
}

class Marker extends StatelessWidget {
  const Marker({super.key, required this.width, required this.height});
  final double width, height;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: CustomPaint(
        size: Size(width, height),
        painter: const _SwipePainter(),
      ),
    ),
  );
}

class _SwipePainter extends CustomPainter {
  const _SwipePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(0, h * .22)
        ..lineTo(w * .94, 0)
        ..lineTo(w * .91, h * .18)
        ..lineTo(w, h * .12)
        ..lineTo(w * .94, h * .86)
        ..lineTo(w * .08, h)
        ..lineTo(w * .1, h * .82)
        ..lineTo(0, h * .9)
        ..close(),
      Paint()..color = AppColors.yellow,
    );
  }

  @override
  bool shouldRepaint(_SwipePainter oldDelegate) => false;
}

AppBar pageHeader(BuildContext context, String title, {List<Widget>? actions}) {
  final scale = MediaQuery.textScalerOf(context).scale(20) / 20;
  return AppBar(
    toolbarHeight: 64 * scale.clamp(1, 2),
    titleSpacing: Navigator.canPop(context) ? 6 : 16,
    title: Text(
      title,
      maxLines: 2,
      softWrap: true,
      style: MediaQuery.sizeOf(context).width < 360 && actions != null
          ? const TextStyle(fontSize: 18)
          : null,
    ),
    actions: actions,
  );
}
