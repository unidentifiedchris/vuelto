import 'package:flutter/material.dart';

const ivory = Color(0xFFF7F4EC);
const ink = Color(0xFF142C28);
const green = Color(0xFF0C594E);
const amber = Color(0xFFF2B84B);
const paper = Color(0xFFFFFDF6);
const softGreen = Color(0xFFDBE9DF);
const softClay = Color(0xFFF7E6E0);
const clay = Color(0xFFA9503B);
const muted = Color(0xFF4D645C);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: green).copyWith(
    primary: green,
    onPrimary: Colors.white,
    secondary: const Color(0xFF735415),
    surface: paper,
    onSurface: ink,
    onSurfaceVariant: muted,
    secondaryContainer: softGreen,
    onSecondaryContainer: ink,
    outline: const Color(0xFF62776F),
    outlineVariant: const Color(0xFFD8E0D6),
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: ivory,
    appBarTheme: const AppBarThemeData(
      backgroundColor: ivory, foregroundColor: ink, scrolledUnderElevation: 0,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: paper, indicatorColor: softGreen, height: 72, elevation: 0,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
    ),
    inputDecorationTheme: const InputDecorationThemeData(
      filled: true,
      fillColor: paper,
      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
  );
}

const tabular = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);
