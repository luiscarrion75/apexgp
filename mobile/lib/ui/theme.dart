import 'package:material_ui/material_ui.dart';

/// Colores del auto 3D, para que la app y el modelo se vean como un conjunto.
const amber = Color(0xFFF5B335);
const background = Color(0xFF12101C);
const surface = Color(0xFF1E1A30);

const tabular = [FontFeature.tabularFigures()];

final appTheme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: background,
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF5B3DC4),
    brightness: Brightness.dark,
    primary: amber,
    onPrimary: const Color(0xFF241A00),
    surface: background,
  ),
  appBarTheme: const AppBarTheme(backgroundColor: background),
  navigationBarTheme: const NavigationBarThemeData(backgroundColor: surface),
);
