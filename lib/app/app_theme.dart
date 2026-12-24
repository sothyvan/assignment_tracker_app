import 'package:flutter/material.dart';

import 'app_colors.dart';

ThemeData buildAppTheme() {
  const ink = AppColors.ink;
  const placeholder = Color(0xff706b65);
  const appFont = 'Plus Jakarta Sans';
  const radius = BorderRadius.all(Radius.circular(12));
  const shape = RoundedRectangleBorder(borderRadius: radius);
  const inputBorder = OutlineInputBorder(
    borderRadius: radius,
    borderSide: outline,
  );
  return ThemeData(
    fontFamily: appFont,
    hintColor: placeholder,
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        ...const PageTransitionsTheme().builders,
        TargetPlatform.windows: const _ShortFadeTransitionsBuilder(),
        TargetPlatform.linux: const _ShortFadeTransitionsBuilder(),
        TargetPlatform.macOS: const _ShortFadeTransitionsBuilder(),
      },
    ),
    colorScheme: const ColorScheme.light(
      primary: ink,
      surface: AppColors.ivory,
      onSurface: ink,
      surfaceContainer: AppColors.peach,
      surfaceContainerLow: AppColors.ivory,
      surfaceContainerHigh: AppColors.ivory,
      surfaceContainerLowest: AppColors.ivory,
      onPrimary: AppColors.ivory,
      primaryContainer: AppColors.peach,
      onPrimaryContainer: ink,
      secondary: ink,
      onSecondary: AppColors.ivory,
      secondaryContainer: AppColors.peach,
      onSecondaryContainer: ink,
      onSurfaceVariant: ink,
      outline: ink,
      outlineVariant: ink,
      surfaceContainerHighest: AppColors.peach,
      error: Color(0xFF9A3030),
      errorContainer: AppColors.peach,
      onErrorContainer: ink,
      surfaceTint: Colors.transparent,
    ),
    dividerTheme: const DividerThemeData(color: ink, thickness: 1),
    iconTheme: const IconThemeData(color: ink, size: 20),
    textTheme: const TextTheme(
      titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
      titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(fontWeight: FontWeight.w500),
      bodyMedium: TextStyle(
        fontWeight: FontWeight.w500,
        fontSize: 14,
        height: 1.4,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.ivory,
      foregroundColor: ink,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 64,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        color: ink,
        fontFamily: appFont,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
      shape: Border(bottom: BorderSide(color: ink)),
    ),
    cardTheme: const CardThemeData(
      color: AppColors.peach,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(side: outline, borderRadius: panelRadius),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      hintStyle: TextStyle(color: placeholder),
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: ink, width: 2.5),
      ),
      errorMaxLines: 6,
      prefixIconColor: ink,
      suffixIconColor: ink,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      iconTheme: WidgetStatePropertyAll(IconThemeData(color: ink, size: 24)),
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(
          fontFamily: appFont,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
      ),
      elevation: 0,
      height: 72,
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        backgroundColor: AppColors.ivory,
        side: outline,
        shape: shape,
        minimumSize: const Size(64, 44),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        foregroundColor: AppColors.ivory,
        backgroundColor: ink,
        shape: shape,
        minimumSize: const Size(64, 44),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.ivory,
      modalBackgroundColor: AppColors.ivory,
      shape: RoundedRectangleBorder(
        side: outline,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
    ),
    datePickerTheme: const DatePickerThemeData(
      dayStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      weekdayStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      toggleButtonTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
      headerHeadlineStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
      backgroundColor: AppColors.ivory,
      shape: RoundedRectangleBorder(side: outline, borderRadius: panelRadius),
      headerBackgroundColor: AppColors.peach,
      headerForegroundColor: ink,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.ivory,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: ink, width: 2),
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: ink,
      contentTextStyle: TextStyle(color: AppColors.ivory, fontFamily: appFont),
      behavior: SnackBarBehavior.floating,
      shape: shape,
    ),
  );
}

class _ShortFadeTransitionsBuilder extends PageTransitionsBuilder {
  const _ShortFadeTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 180);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return FadeTransition(opacity: animation, child: child);
  }
}
