import 'package:flutter/material.dart';

const List<FontFeature> tabularNumFeatures = [FontFeature.tabularFigures()];

class CategoryPalette {
  final Color bg;
  final Color bar;
  final Color text;

  const CategoryPalette({
    required this.bg,
    required this.bar,
    required this.text,
  });
}

class TarangPalette {
  final Brightness brightness;
  final Color bgPrimary;
  final Color bgSecondary;
  final Color bgTertiary;
  final Color bgElevated;
  final Color bgScrim;
  final Color headerBlurBg;
  final Color borderHairline;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color accentBlue;
  final Color accentBlueTint;
  final Color accentRed;
  final Color accentRedTint;
  final Color accentAmber;
  final Color accentAmberBg;
  final Color todayColumnBg;
  final Color periodNumBg;
  final Map<String, CategoryPalette> categories;

  const TarangPalette({
    required this.brightness,
    required this.bgPrimary,
    required this.bgSecondary,
    required this.bgTertiary,
    required this.bgElevated,
    required this.bgScrim,
    required this.headerBlurBg,
    required this.borderHairline,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accentBlue,
    required this.accentBlueTint,
    required this.accentRed,
    required this.accentRedTint,
    required this.accentAmber,
    required this.accentAmberBg,
    required this.todayColumnBg,
    required this.periodNumBg,
    required this.categories,
  });

  bool get isDark => brightness == Brightness.dark;

  CategoryPalette category(String? id) {
    return categories[id] ?? categories['activity']!;
  }

  static const TarangPalette light = TarangPalette(
    brightness: Brightness.light,
    bgPrimary: Color(0xFFFFFFFF),
    bgSecondary: Color(0xFFF5F5F7),
    bgTertiary: Color(0xFFF2F2F7),
    bgElevated: Color(0xFFFFFFFF),
    bgScrim: Color(0x52000000),
    headerBlurBg: Color(0xDBFFFFFF),
    borderHairline: Color(0xFFE5E5EA),
    borderStrong: Color(0xFFD1D1D6),
    textPrimary: Color(0xFF1D1D1F),
    textSecondary: Color(0xFF6E6E73),
    textTertiary: Color(0xFF8E8E93),
    accentBlue: Color(0xFF007AFF),
    accentBlueTint: Color(0x1A007AFF),
    accentRed: Color(0xFFFF3B30),
    accentRedTint: Color(0x1AFF3B30),
    accentAmber: Color(0xFFB25000),
    accentAmberBg: Color(0x24FF9500),
    todayColumnBg: Color(0x05FF3B30),
    periodNumBg: Color(0xA6FFFFFF),
    categories: {
      'math': CategoryPalette(
        bg: Color.fromRGBO(0, 122, 255, 0.09),
        bar: Color(0xFF007AFF),
        text: Color(0xFF004999),
      ),
      'phys': CategoryPalette(
        bg: Color.fromRGBO(88, 86, 214, 0.09),
        bar: Color(0xFF5856D6),
        text: Color(0xFF3634A3),
      ),
      'chem': CategoryPalette(
        bg: Color.fromRGBO(0, 168, 150, 0.10),
        bar: Color(0xFF00897B),
        text: Color(0xFF00574B),
      ),
      'bio': CategoryPalette(
        bg: Color.fromRGBO(40, 167, 69, 0.10),
        bar: Color(0xFF28A745),
        text: Color(0xFF17662A),
      ),
      'eng': CategoryPalette(
        bg: Color.fromRGBO(255, 149, 0, 0.11),
        bar: Color(0xFFD97706),
        text: Color(0xFF7C3F00),
      ),
      'thai': CategoryPalette(
        bg: Color.fromRGBO(255, 45, 85, 0.09),
        bar: Color(0xFFE0245E),
        text: Color(0xFF8C1238),
      ),
      'social': CategoryPalette(
        bg: Color.fromRGBO(175, 82, 222, 0.09),
        bar: Color(0xFF9F3ED5),
        text: Color(0xFF5B1B82),
      ),
      'tech': CategoryPalette(
        bg: Color.fromRGBO(14, 165, 233, 0.10),
        bar: Color(0xFF0284C7),
        text: Color(0xFF075985),
      ),
      'arts': CategoryPalette(
        bg: Color.fromRGBO(180, 83, 9, 0.09),
        bar: Color(0xFFB45309),
        text: Color(0xFF6B2F04),
      ),
      'activity': CategoryPalette(
        bg: Color.fromRGBO(100, 116, 139, 0.10),
        bar: Color(0xFF64748B),
        text: Color(0xFF334155),
      ),
      'free': CategoryPalette(
        bg: Color.fromRGBO(142, 142, 147, 0.09),
        bar: Color(0xFFAEAEB2),
        text: Color(0xFF636366),
      ),
    },
  );

  static const TarangPalette dark = TarangPalette(
    brightness: Brightness.dark,
    bgPrimary: Color(0xFF000000),
    bgSecondary: Color(0xFF1C1C1E),
    bgTertiary: Color(0xFF2C2C2E),
    bgElevated: Color(0xFF1C1C1E),
    bgScrim: Color(0xA6000000),
    headerBlurBg: Color(0xD6000000),
    borderHairline: Color(0xFF2C2C2E),
    borderStrong: Color(0xFF3A3A3C),
    textPrimary: Color(0xFFF5F5F7),
    textSecondary: Color(0xFF98989D),
    textTertiary: Color(0xFF636366),
    accentBlue: Color(0xFF0A84FF),
    accentBlueTint: Color(0x2E0A84FF),
    accentRed: Color(0xFFFF453A),
    accentRedTint: Color(0x2EFF453A),
    accentAmber: Color(0xFFFFD60A),
    accentAmberBg: Color(0x29FFD60A),
    todayColumnBg: Color(0x0AFF453A),
    periodNumBg: Color(0x59000000),
    categories: {
      'math': CategoryPalette(
        bg: Color.fromRGBO(10, 132, 255, 0.18),
        bar: Color(0xFF0A84FF),
        text: Color(0xFF82C2FF),
      ),
      'phys': CategoryPalette(
        bg: Color.fromRGBO(94, 92, 230, 0.20),
        bar: Color(0xFF7D7AFF),
        text: Color(0xFFB8B6FF),
      ),
      'chem': CategoryPalette(
        bg: Color.fromRGBO(48, 209, 192, 0.17),
        bar: Color(0xFF30D1C0),
        text: Color(0xFF8AECE1),
      ),
      'bio': CategoryPalette(
        bg: Color.fromRGBO(48, 209, 88, 0.17),
        bar: Color(0xFF30D158),
        text: Color(0xFF8DECA4),
      ),
      'eng': CategoryPalette(
        bg: Color.fromRGBO(255, 159, 10, 0.18),
        bar: Color(0xFFFF9F0A),
        text: Color(0xFFFFD080),
      ),
      'thai': CategoryPalette(
        bg: Color.fromRGBO(255, 55, 95, 0.18),
        bar: Color(0xFFFF375F),
        text: Color(0xFFFF9BB0),
      ),
      'social': CategoryPalette(
        bg: Color.fromRGBO(191, 90, 242, 0.18),
        bar: Color(0xFFBF5AF2),
        text: Color(0xFFE0A8FF),
      ),
      'tech': CategoryPalette(
        bg: Color.fromRGBO(56, 189, 248, 0.18),
        bar: Color(0xFF38BDF8),
        text: Color(0xFF9BDFFF),
      ),
      'arts': CategoryPalette(
        bg: Color.fromRGBO(245, 158, 11, 0.18),
        bar: Color(0xFFF59E0B),
        text: Color(0xFFFCD378),
      ),
      'activity': CategoryPalette(
        bg: Color.fromRGBO(148, 163, 184, 0.17),
        bar: Color(0xFF94A3B8),
        text: Color(0xFFCBD5E1),
      ),
      'free': CategoryPalette(
        bg: Color.fromRGBO(142, 142, 147, 0.14),
        bar: Color(0xFF636366),
        text: Color(0xFFAEAEB2),
      ),
    },
  );

  static TarangPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

class TarangTheme {
  static const String fontFamily = 'IBM Plex Sans Thai';

  static ThemeData light() => _build(TarangPalette.light);
  static ThemeData dark() => _build(TarangPalette.dark);

  static ThemeData _build(TarangPalette p) {
    final isDark = p.isDark;
    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: p.bgPrimary,
      colorScheme: ColorScheme(
        brightness: p.brightness,
        primary: p.accentBlue,
        onPrimary: Colors.white,
        secondary: p.bgSecondary,
        onSecondary: p.textPrimary,
        error: p.accentRed,
        onError: Colors.white,
        surface: p.bgPrimary,
        onSurface: p.textPrimary,
      ),
      dividerColor: p.borderHairline,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? p.bgTertiary : p.textPrimary,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
