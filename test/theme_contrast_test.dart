import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';

double contrast(Color a, Color b) {
  final hi = max(a.computeLuminance(), b.computeLuminance());
  final lo = min(a.computeLuminance(), b.computeLuminance());
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final (name, theme, t) in [
    ('dark', AppTheme.dark, AppTokens.dark),
    ('light', AppTheme.light, AppTokens.light),
  ]) {
    final s = theme.colorScheme;
    test('$name theme semantic tokens and ColorScheme meet WCAG AA', () {
      expect(contrast(s.onSurface, s.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(s.onSurfaceVariant, s.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(s.primary, s.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(s.onPrimary, s.primary), greaterThanOrEqualTo(4.5));
      expect(contrast(s.onSurfaceVariant, s.surfaceContainer), greaterThanOrEqualTo(4.5));

      expect(contrast(t.text, t.background), greaterThanOrEqualTo(4.5));
      expect(contrast(t.textMuted, t.background), greaterThanOrEqualTo(4.5));
      expect(contrast(t.textMuted, t.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(t.onAction, t.action), greaterThanOrEqualTo(4.5));
      expect(contrast(t.action, t.background), greaterThanOrEqualTo(4.5));
      expect(contrast(t.onActionSubtle, t.actionSubtle), greaterThanOrEqualTo(4.5));
      expect(contrast(t.focus, t.background), greaterThanOrEqualTo(3.0));
      expect(contrast(t.controlBorder, t.surface), greaterThanOrEqualTo(3.0));
      expect(contrast(t.danger, t.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(t.onDanger, t.danger), greaterThanOrEqualTo(4.5));
      expect(contrast(t.success, t.surface), greaterThanOrEqualTo(4.5));
    });
  }
}
