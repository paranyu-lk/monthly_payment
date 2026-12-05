import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/presentation/worksheet_theme.dart';

void main() {
  test('UI-1 agreed palette keeps normal text and field focus readable', () {
    final theme = worksheetTheme();
    final scheme = theme.colorScheme;
    expect(theme.scaffoldBackgroundColor, const Color(0xFFEFE8DD));
    expect(scheme.secondary, const Color(0xFF76ABAE));
    expect(scheme.onSurface, const Color(0xFF303841));
    expect(scheme.primary, const Color(0xFFFF5722));

    double contrast(Color a, Color b) {
      final values = [a.computeLuminance(), b.computeLuminance()]..sort();
      return (values.last + .05) / (values.first + .05);
    }

    for (final (foreground, background) in [
      (scheme.onPrimary, scheme.primary),
      (scheme.onSecondary, scheme.secondary),
      (scheme.onSurface, theme.scaffoldBackgroundColor),
      (scheme.onSurfaceVariant, scheme.surface),
      (scheme.onSecondaryContainer, scheme.secondaryContainer),
      (scheme.error, scheme.surface),
      (scheme.onErrorContainer, scheme.errorContainer),
    ]) {
      expect(contrast(foreground, background), greaterThanOrEqualTo(4.5));
    }
    final focus = theme.inputDecorationTheme.focusedBorder!;
    expect(
      contrast(theme.textSelectionTheme.cursorColor!, scheme.surface),
      greaterThanOrEqualTo(3),
    );
    expect(
      contrast(focus.borderSide.color, scheme.surface),
      greaterThanOrEqualTo(3),
    );
    expect(
      theme.filledButtonTheme.style!.minimumSize!.resolve({})!.height,
      greaterThanOrEqualTo(48),
    );
  });
}
