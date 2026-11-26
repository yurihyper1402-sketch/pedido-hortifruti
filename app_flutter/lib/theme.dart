import 'package:flutter/material.dart';

abstract final class HortiColors {
  static const green = Color(0xFF31B45B);
  static const darkGreen = Color(0xFF166534);
  static const lightGreen = Color(0xFFEAF8EE);
  static const orange = Color(0xFFF47A35);
  static const ink = Color(0xFF20242A);
  static const muted = Color(0xFF737B88);
  static const canvas = Color(0xFFF7F7F1);
  static const field = Color(0xFFF0F4F7);
}

ThemeData buildHortiTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: HortiColors.green,
    primary: HortiColors.green,
    secondary: HortiColors.orange,
    surface: Colors.white,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: HortiColors.canvas,
    fontFamily: 'Arial',
    appBarTheme: const AppBarTheme(
      backgroundColor: HortiColors.canvas,
      foregroundColor: HortiColors.ink,
      elevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: HortiColors.field,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: HortiColors.green, width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: HortiColors.green,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
  );
}

class CarrotMark extends StatelessWidget {
  const CarrotMark({super.key, this.size = 42, this.color = Colors.white});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: -0.35,
        child: Icon(Icons.eco_rounded, size: size, color: color),
      );
}

String productEmoji(String name) {
  final value = name.toLowerCase();
  if (value.contains('tomate')) return '🍅';
  if (value.contains('brócol') || value.contains('brocol')) return '🥦';
  if (value.contains('cenoura')) return '🥕';
  if (value.contains('berinjela')) return '🍆';
  if (value.contains('piment')) return '🫑';
  if (value.contains('batata')) return '🥔';
  if (value.contains('banana')) return '🍌';
  if (value.contains('maç') || value.contains('maca')) return '🍎';
  return '🥬';
}

String money(double value) =>
    'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';

String unitLabel(String unit) => switch (unit.toUpperCase()) {
      'UNIDADE' => 'unidade',
      'CAIXA' => 'caixa',
      'MEIA_CAIXA' => '½ caixa',
      'KG' => 'kg',
      'DEZ_KG' => '10 kg',
      _ => unit.toLowerCase(),
    };
