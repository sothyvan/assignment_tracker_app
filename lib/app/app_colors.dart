import 'package:flutter/material.dart';

abstract final class AppColors {
  static const ivory = Color(0xfffff9f0);
  static const peach = Color(0xffffe3cd);
  static const yellow = Color(0xffffdc18);
  static const ink = Color(0xff121212);
  static const completedTint = Color(0xff86dea0);
  static const overdueTint = Color(0xffff6b6b);
  static const highPriority = Color(0xffffaa5b);
  static const mediumPriority = Color(0xffffe58a);
  static const lowPriority = Color(0xff8ed9f5);
  static const notSet = Color(0xffe5e5e5);
}

const outline = BorderSide(color: AppColors.ink, width: 1.5);
const panelRadius = BorderRadius.all(Radius.circular(14));
const hardShadow = [BoxShadow(color: AppColors.ink, offset: Offset(2, 3))];
const panelDecoration = BoxDecoration(
  color: AppColors.peach,
  border: Border.fromBorderSide(outline),
  borderRadius: panelRadius,
);
