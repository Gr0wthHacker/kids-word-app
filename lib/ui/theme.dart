import 'package:material_ui/material_ui.dart';

/// Colors chosen for at least 4.5:1 contrast for text on their usual backgrounds.
class LarkColors {
  static const ink = Color(0xFF233042);
  static const inkSoft = Color(0xFF4A5A70);
  static const paper = Color(0xFFFFF8EC);
  static const sun = Color(0xFFFFC93C);
  static const sunDeep = Color(0xFFF2A007);
  static const leaf = Color(0xFF3FAE6A);
  static const leafDeep = Color(0xFF1F7A47);
  static const sky = Color(0xFF59B7F0);
  static const skyDeep = Color(0xFF1F6FB8);
  static const berry = Color(0xFFE5487B);
  static const plum = Color(0xFF8A5CF6);
  static const coral = Color(0xFFFF7A59);
  static const cream = Color(0xFFFFFFFF);
  static const good = Color(0xFF22A45D);
  static const hint = Color(0xFFFFE066);

  /// Lark body colors the child can pick.
  static const larkBodies = [
    Color(0xFFFFB547),
    Color(0xFF6CC4FF),
    Color(0xFFFF8FB1),
    Color(0xFF7ED87E),
    Color(0xFFB39DFF),
    Color(0xFFFF8A65),
    Color(0xFF4DD0C8),
    Color(0xFFF7E26B),
  ];

  /// Tile colors cycle for letter tiles and cards.
  static const tiles = [sky, leaf, berry, plum, coral, sunDeep];
}

class LarkText {
  static const body = 'Andika';
  static const display = 'Baloo2';
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: LarkColors.sky, primary: LarkColors.skyDeep, surface: LarkColors.paper),
    fontFamily: LarkText.body,
    scaffoldBackgroundColor: LarkColors.paper,
  );
  return base.copyWith(
    textTheme: base.textTheme
        .apply(bodyColor: LarkColors.ink, displayColor: LarkColors.ink)
        .copyWith(
          displayLarge: const TextStyle(fontFamily: LarkText.display, fontWeight: FontWeight.w800, color: LarkColors.ink),
          headlineMedium: const TextStyle(fontFamily: LarkText.display, fontWeight: FontWeight.w700, color: LarkColors.ink),
          titleLarge: const TextStyle(fontFamily: LarkText.display, fontWeight: FontWeight.w700, color: LarkColors.ink),
        ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(64, 56),
        textStyle: const TextStyle(fontFamily: LarkText.display, fontSize: 20, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    ),
  );
}
