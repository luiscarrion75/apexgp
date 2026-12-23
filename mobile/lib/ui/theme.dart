import 'package:material_ui/material_ui.dart';

/// Paleta carbono oscuro con acento cian eléctrico.
const amber = Color(0xFF00E5FF);
const background = Color(0xFF0D1117);
const surface = Color(0xFF161B22);

const tabular = [FontFeature.tabularFigures()];

final appTheme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: background,
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF0091EA),
    brightness: Brightness.dark,
    primary: amber,
    onPrimary: const Color(0xFF001F24),
    surface: background,
  ),
  appBarTheme: const AppBarTheme(backgroundColor: background),
  navigationBarTheme: const NavigationBarThemeData(backgroundColor: surface),
);
