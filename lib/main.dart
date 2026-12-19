import 'package:flutter/material.dart';

import 'app/app_colors.dart';
import 'app/app_shell.dart';

void main() {
  runApp(const AssignmentTrackerApp());
}

class AssignmentTrackerApp extends StatelessWidget {
  const AssignmentTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    const black = Color(0xFF000000);
    const appFont = 'Plus Jakarta Sans';
    const gray = Color(0xFF555555);
    const border = Color(0xFF929292);
    const divider = Color(0xFFD6D6D6);
    const radius = BorderRadius.all(Radius.circular(8));
    const shape = RoundedRectangleBorder(borderRadius: radius);
    const inputBorder = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: border),
    );
    return MaterialApp(
      title: 'Assignment Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: appFont,
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            ...const PageTransitionsTheme().builders,
            TargetPlatform.windows: const _ShortFadeTransitionsBuilder(),
            TargetPlatform.linux: const _ShortFadeTransitionsBuilder(),
            TargetPlatform.macOS: const _ShortFadeTransitionsBuilder(),
          },
        ),
        colorScheme: const ColorScheme.light(
          primary: black,
          onPrimary: Colors.white,
          primaryContainer: Color(0xFFE9E9E9),
          onPrimaryContainer: black,
          secondary: gray,
          onSecondary: Colors.white,
          secondaryContainer: Color(0xFFE9E9E9),
          onSecondaryContainer: black,
          surface: Colors.white,
          onSurface: black,
          onSurfaceVariant: gray,
          outline: border,
          outlineVariant: divider,
          surfaceContainerHighest: Color(0xFFF1F1F1),
          error: Color(0xFF9A3030),
          errorContainer: AppColors.overdueTint,
          onErrorContainer: black,
          surfaceTint: Colors.transparent,
        ),
        scaffoldBackgroundColor: Colors.white,
        dividerTheme: const DividerThemeData(color: divider, thickness: 1),
        iconTheme: const IconThemeData(color: black, size: 20),
        textTheme: const TextTheme(
          titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          bodyMedium: TextStyle(fontSize: 14, height: 1.4),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: black,
          centerTitle: false,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 64,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: TextStyle(
            color: black,
            fontFamily: appFont,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
          shape: Border(bottom: BorderSide(color: divider, width: 1)),
        ),
        cardTheme: const CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: border),
            borderRadius: radius,
          ),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: false,
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          border: inputBorder,
          enabledBorder: inputBorder,
          focusedBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: black, width: 1.5),
          ),
          errorMaxLines: 3,
          prefixIconColor: gray,
          suffixIconColor: gray,
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: Color(0xFFE5E5E5),
          elevation: 0,
          height: 72,
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: black,
            side: const BorderSide(color: black),
            shape: shape,
            minimumSize: const Size(64, 44),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: black,
            shape: shape,
            minimumSize: const Size(64, 44),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          ),
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 4,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: black, width: 2),
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: Color(0xFF242424),
          contentTextStyle: TextStyle(color: Colors.white, fontFamily: appFont),
          behavior: SnackBarBehavior.floating,
          shape: shape,
        ),
      ),
      home: const AppShell(),
    );
  }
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
