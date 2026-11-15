import 'package:flutter/material.dart';

/// Light and dark themes from one seed color. Widgets read colors and text
/// styles from `Theme.of(context)`, never hardcoded values.
abstract final class AppTheme {
  static const _seed = Colors.deepPurple;

  static final ThemeData light = ThemeData(colorSchemeSeed: _seed);

  static final ThemeData dark = ThemeData(
    colorSchemeSeed: _seed,
    brightness: Brightness.dark,
  );
}
