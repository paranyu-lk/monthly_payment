import 'package:flutter/material.dart';

/// The agreed palette, with derived surfaces and readable foregrounds.
abstract final class WorksheetColors {
  static const cream = Color(0xFFEFE8DD);
  static const teal = Color(0xFF76ABAE);
  static const charcoal = Color(0xFF303841);
  static const orange = Color(0xFFFF5722);
  static const surface = Color(0xFFF9F5EF);
  static const tint = Color(0xFFD9E5E2);
  static const muted = Color(0xFF5C6268);
  static const line = Color(0xFFC9C5BD);
  // Charcoal/white on orange do not meet normal-text contrast requirements.
  static const buttonInk = Color(0xFF151D25);
}

ThemeData worksheetTheme() {
  const scheme = ColorScheme.light(
    primary: WorksheetColors.orange,
    onPrimary: WorksheetColors.buttonInk,
    primaryContainer: Color(0xFFFFDBCD),
    onPrimaryContainer: WorksheetColors.charcoal,
    secondary: WorksheetColors.teal,
    onSecondary: WorksheetColors.charcoal,
    secondaryContainer: WorksheetColors.tint,
    onSecondaryContainer: WorksheetColors.charcoal,
    tertiary: WorksheetColors.charcoal,
    onTertiary: WorksheetColors.cream,
    surface: WorksheetColors.surface,
    onSurface: WorksheetColors.charcoal,
    onSurfaceVariant: WorksheetColors.muted,
    surfaceContainerHighest: WorksheetColors.tint,
    outline: WorksheetColors.muted,
    outlineVariant: WorksheetColors.line,
    error: Color(0xFF9F2335),
    onError: Colors.white,
    errorContainer: Color(0xFFFCE7E8),
    onErrorContainer: Color(0xFF761626),
    surfaceTint: Colors.transparent,
  );
  final text = ThemeData.light().textTheme.apply(
    bodyColor: scheme.onSurface,
    displayColor: scheme.onSurface,
  );
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(20)),
  );
  const fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(14)),
    borderSide: BorderSide(color: WorksheetColors.muted),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: WorksheetColors.cream,
    textTheme: text.copyWith(
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: WorksheetColors.cream,
      foregroundColor: WorksheetColors.charcoal,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    cardTheme: const CardThemeData(
      color: WorksheetColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: shape,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.onSurface,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    ),
    inputDecorationTheme: const InputDecorationThemeData(
      filled: true,
      fillColor: WorksheetColors.surface,
      contentPadding: EdgeInsets.all(16),
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide(color: WorksheetColors.charcoal, width: 2),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: WorksheetColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: shape,
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: WorksheetColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: shape,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: WorksheetColors.charcoal,
      contentTextStyle: text.bodyMedium?.copyWith(color: WorksheetColors.cream),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: const DividerThemeData(
      color: WorksheetColors.line,
      thickness: 1,
      space: 1,
    ),
    expansionTileTheme: const ExpansionTileThemeData(
      iconColor: WorksheetColors.charcoal,
      collapsedIconColor: WorksheetColors.charcoal,
      textColor: WorksheetColors.charcoal,
      collapsedTextColor: WorksheetColors.charcoal,
      shape: Border(),
      collapsedShape: Border(),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: WorksheetColors.charcoal,
      linearTrackColor: WorksheetColors.tint,
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: WorksheetColors.charcoal,
      selectionColor: WorksheetColors.tint,
      selectionHandleColor: WorksheetColors.charcoal,
    ),
  );
}
