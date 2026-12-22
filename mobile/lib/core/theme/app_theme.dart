
import 'package:flutter/material.dart';

class AppColors {
  static const top = Color(0xFF3B4043);
  static const bottom = Color(0xFF151718);
  static const card = Color(0xFF24272A);
  static const muted = Color(0xFFA0A5A9);
  static const mint = Color(0xFF8EE8BE);
}

class _GradientPages extends PageTransitionsBuilder {
  const _GradientPages();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(
      opacity: animation,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.top, AppColors.bottom],
          ),
        ),
        child: child,
      ),
    );
  }
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.mint,
    brightness: Brightness.dark,
  ).copyWith(
    primary: AppColors.mint,
    onPrimary: AppColors.bottom,
    surface: AppColors.card,
    onSurfaceVariant: AppColors.muted,
  );

  final pill = FilledButton.styleFrom(
    backgroundColor: Colors.white,
    foregroundColor: AppColors.bottom,
    minimumSize: const Size(64, 52),
    shape: const StadiumBorder(),
  );

  OutlineInputBorder field(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: color),
    );
  }

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const _GradientPages(),
      },
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: true,
    ),
    cardTheme: CardThemeData(
      color: AppColors.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(style: pill),
    floatingActionButtonTheme:
        const FloatingActionButtonThemeData(
      backgroundColor: AppColors.mint,
      foregroundColor: AppColors.bottom,
      shape: StadiumBorder(),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      border: field(Colors.transparent),
      enabledBorder: field(Colors.transparent),
      focusedBorder: field(AppColors.mint),
    ),
  );
}
