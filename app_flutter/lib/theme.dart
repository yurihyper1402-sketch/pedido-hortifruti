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

class HortiLeafMark extends StatelessWidget {
  const HortiLeafMark({super.key, this.size = 42, this.color = Colors.white});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _HortiLeafPainter(color),
      );
}

class _HortiLeafPainter extends CustomPainter {
  const _HortiLeafPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 108;
    canvas.save();
    canvas.scale(scale);
    final leaf = Path()
      ..moveTo(77, 9)
      ..cubicTo(55, 17, 28, 34, 24, 55)
      ..cubicTo(20, 74, 38, 86, 54, 78)
      ..cubicTo(75, 67, 84, 38, 77, 9)
      ..close();
    canvas.drawPath(leaf, Paint()..color = color);
    final vein = Path()
      ..moveTo(42, 70)
      ..cubicTo(52, 55, 65, 33, 76, 11);
    canvas.drawPath(
      vein,
      Paint()
        ..color = HortiColors.green
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HortiLeafPainter oldDelegate) =>
      oldDelegate.color != color;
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
