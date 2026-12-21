import 'package:blackhole/Helpers/config.dart';
import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';

// ignore: avoid_classes_with_only_static_members
class AppTheme {
  static MyTheme get currentTheme => GetIt.I<MyTheme>();
  static ThemeMode get themeMode => GetIt.I<MyTheme>().currentTheme();

  static ThemeData lightTheme({
    required BuildContext context,
  }) {
    return ThemeData(
      useMaterial3: false,
      brightness: Brightness.light,
      visualDensity: VisualDensity.adaptivePlatformDensity,
      scaffoldBackgroundColor: EclipseColors.bgLight,
      canvasColor: EclipseColors.bgLight,
      cardColor: EclipseColors.surfaceCardLight,
      dialogBackgroundColor: EclipseColors.surfaceCardLight,
      dividerColor: EclipseColors.borderLight,
      disabledColor: const Color(0xFF9A92AA),
      indicatorColor: EclipseColors.primaryLight,
      splashColor: EclipseColors.primaryLight.withOpacity(0.12),
      highlightColor: EclipseColors.primaryLight.withOpacity(0.06),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: EclipseColors.primaryLight,
          backgroundColor: Colors.transparent,
          elevation: 0.0,
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        selectionHandleColor: EclipseColors.primaryLight,
        cursorColor: EclipseColors.primaryLight,
        selectionColor: EclipseColors.primaryLight.withOpacity(0.2),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(width: 1.5, color: EclipseColors.primaryLight),
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14.0),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: EclipseColors.bgLight,
        foregroundColor: EclipseColors.textPrimaryLight,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarIconBrightness: Brightness.dark,
          statusBarColor: Colors.transparent,
        ),
      ),
      cardTheme: CardTheme(
        color: EclipseColors.surfaceCardLight,
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.0),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: EclipseColors.primaryLight,
      ),
      iconTheme: const IconThemeData(
        color: EclipseColors.textPrimaryLight,
        opacity: 1.0,
        size: 24.0,
      ),
      colorScheme: const ColorScheme.light(
        primary: EclipseColors.primaryLight,
        secondary: EclipseColors.primaryLight,
        tertiary: Color(0xFF9855F5),
        surface: EclipseColors.surfaceCardLight,
        onSurface: EclipseColors.textPrimaryLight,
        background: EclipseColors.bgLight,
        onBackground: EclipseColors.textPrimaryLight,
        error: EclipseColors.error,
      ),
    );
  }

  static ThemeData darkTheme({
    required BuildContext context,
  }) {
    return ThemeData(
      useMaterial3: false,
      brightness: Brightness.dark,
      visualDensity: VisualDensity.adaptivePlatformDensity,
      scaffoldBackgroundColor: EclipseColors.bgDark,
      canvasColor: EclipseColors.surfaceLowestDark,
      cardColor: EclipseColors.surfaceCardDark,
      dialogBackgroundColor: EclipseColors.surfaceHighDark,
      dividerColor: EclipseColors.separatorDark,
      disabledColor: EclipseColors.disabledDark,
      indicatorColor: EclipseColors.primary,
      splashColor: EclipseColors.primary.withOpacity(0.14),
      highlightColor: EclipseColors.primary.withOpacity(0.08),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: EclipseColors.secondary,
          backgroundColor: Colors.transparent,
          elevation: 0.0,
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        selectionHandleColor: EclipseColors.secondary,
        cursorColor: EclipseColors.secondary,
        selectionColor: EclipseColors.primary.withOpacity(0.35),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(width: 1.5, color: EclipseColors.primary),
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14.0),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: EclipseColors.bgDark,
        foregroundColor: EclipseColors.textPrimaryDark,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarIconBrightness: Brightness.light,
          statusBarColor: Colors.transparent,
        ),
      ),
      cardTheme: CardTheme(
        color: EclipseColors.surfaceCardDark,
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.0),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: EclipseColors.primary,
      ),
      iconTheme: const IconThemeData(
        color: EclipseColors.textPrimaryDark,
        opacity: 1.0,
        size: 24.0,
      ),
      colorScheme: const ColorScheme.dark(
        primary: EclipseColors.primary,
        onPrimary: EclipseColors.bgDark,
        secondary: EclipseColors.secondary,
        onSecondary: EclipseColors.bgDark,
        tertiary: EclipseColors.secondary,
        surface: EclipseColors.surfaceCardDark,
        onSurface: EclipseColors.textPrimaryDark,
        background: EclipseColors.bgDark,
        onBackground: EclipseColors.textPrimaryDark,
        error: EclipseColors.error,
      ),
    );
  }
}
