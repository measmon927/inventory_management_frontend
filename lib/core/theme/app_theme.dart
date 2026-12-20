import 'package:flutter/material.dart';

/// Design tokens matching the Stock Manager UI.
@immutable
class StockManagerColors extends ThemeExtension<StockManagerColors> {
  final Color background;
  final Color surface;
  final Color border;
  final Color primary;
  final Color primaryLight;
  final Color textPrimary;
  final Color textSecondary;
  final Color green;
  final Color greenSoft;
  final Color orange;
  final Color orangeSoft;
  final Color red;
  final Color redSoft;
  final Color blue;
  final Color blueSoft;
  final Color qtyChipBg;

  const StockManagerColors({
    required this.background,
    required this.surface,
    required this.border,
    required this.primary,
    required this.primaryLight,
    required this.textPrimary,
    required this.textSecondary,
    required this.green,
    required this.greenSoft,
    required this.orange,
    required this.orangeSoft,
    required this.red,
    required this.redSoft,
    required this.blue,
    required this.blueSoft,
    required this.qtyChipBg,
  });

  static const light = StockManagerColors(
    background: Color(0xFFF5F6FA),
    surface: Color(0xFFFFFFFF),
    border: Color(0xFFE6E8F0),
    primary: Color(0xFF51129B),
    primaryLight: Color(0xFFEDE7F6),
    textPrimary: Color(0xFF1A1B25),
    textSecondary: Color(0xFF707484),
    green: Color(0xFF389E4A),
    greenSoft: Color(0xFFE3F2E6),
    orange: Color(0xFFF57C00),
    orangeSoft: Color(0xFFFFF3E0),
    red: Color(0xFFE53935),
    redSoft: Color(0xFFFCE8E8),
    blue: Color(0xFF1E88E5),
    blueSoft: Color(0xFFE3F2FD),
    qtyChipBg: Color(0xFFF2EFF4),
  );

  static const dark = StockManagerColors(
    background: Color(0xFF12111A),
    surface: Color(0xFF1D1B29),
    border: Color(0xFF2E2B3F),
    primary: Color(0xFF7E43D2),
    primaryLight: Color(0xFF2B2246),
    textPrimary: Color(0xFFF3F2FA),
    textSecondary: Color(0xFFA09DB5),
    green: Color(0xFF66BB6A),
    greenSoft: Color(0xFF1A3321),
    orange: Color(0xFFFFB74D),
    orangeSoft: Color(0xFF382814),
    red: Color(0xFFEF5350),
    redSoft: Color(0xFF3B1A1D),
    blue: Color(0xFF64B5F6),
    blueSoft: Color(0xFF182C40),
    qtyChipBg: Color(0xFF2A2738),
  );

  List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: background == light.background ? 0.05 : 0.25),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  @override
  StockManagerColors copyWith({
    Color? background,
    Color? surface,
    Color? border,
    Color? primary,
    Color? primaryLight,
    Color? textPrimary,
    Color? textSecondary,
    Color? green,
    Color? greenSoft,
    Color? orange,
    Color? orangeSoft,
    Color? red,
    Color? redSoft,
    Color? blue,
    Color? blueSoft,
    Color? qtyChipBg,
  }) {
    return StockManagerColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      border: border ?? this.border,
      primary: primary ?? this.primary,
      primaryLight: primaryLight ?? this.primaryLight,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      green: green ?? this.green,
      greenSoft: greenSoft ?? this.greenSoft,
      orange: orange ?? this.orange,
      orangeSoft: orangeSoft ?? this.orangeSoft,
      red: red ?? this.red,
      redSoft: redSoft ?? this.redSoft,
      blue: blue ?? this.blue,
      blueSoft: blueSoft ?? this.blueSoft,
      qtyChipBg: qtyChipBg ?? this.qtyChipBg,
    );
  }

  @override
  StockManagerColors lerp(ThemeExtension<StockManagerColors>? other, double t) {
    if (other is! StockManagerColors) return this;
    return StockManagerColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      border: Color.lerp(border, other.border, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryLight: Color.lerp(primaryLight, other.primaryLight, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      green: Color.lerp(green, other.green, t)!,
      greenSoft: Color.lerp(greenSoft, other.greenSoft, t)!,
      orange: Color.lerp(orange, other.orange, t)!,
      orangeSoft: Color.lerp(orangeSoft, other.orangeSoft, t)!,
      red: Color.lerp(red, other.red, t)!,
      redSoft: Color.lerp(redSoft, other.redSoft, t)!,
      blue: Color.lerp(blue, other.blue, t)!,
      blueSoft: Color.lerp(blueSoft, other.blueSoft, t)!,
      qtyChipBg: Color.lerp(qtyChipBg, other.qtyChipBg, t)!,
    );
  }
}

extension StockManagerThemeContext on BuildContext {
  StockManagerColors get sm =>
      Theme.of(this).extension<StockManagerColors>() ?? StockManagerColors.light;
}

class AppTheme {
  static ThemeData light() => _build(StockManagerColors.light, Brightness.light);
  static ThemeData dark() => _build(StockManagerColors.dark, Brightness.dark);

  static ThemeData _build(StockManagerColors c, Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: c.primary,
      brightness: brightness,
      surface: c.surface,
    ).copyWith(
      primary: c.primary,
      onPrimary: Colors.white,
      error: c.red,
      surface: c.surface,
      onSurface: c.textPrimary,
      outline: c.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      dividerColor: c.border,
      extensions: [c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: c.textPrimary,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.textPrimary,
        contentTextStyle: TextStyle(color: c.surface, fontSize: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
