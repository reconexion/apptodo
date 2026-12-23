import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Marco gotico: linea doble con espinas curvas que salen de las esquinas
/// y, en piezas grandes, una punta de lanza al centro de cada lado.
class ThornFrame extends CustomPainter {
  const ThornFrame(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = color;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rect = Offset.zero & size;
    canvas.drawRect(rect, line);
    final small = size.shortestSide < 50;
    if (!small) canvas.drawRect(rect.deflate(4), line..strokeWidth = 0.6);

    final reach = math.min(size.shortestSide * 0.32, 24.0);
    final out = small ? 4.0 : 8.0;
    for (final (x, y, sx, sy) in [
      (0.0, 0.0, 1.0, 1.0),
      (size.width, 0.0, -1.0, 1.0),
      (0.0, size.height, 1.0, -1.0),
      (size.width, size.height, -1.0, -1.0),
    ]) {
      canvas
        ..save()
        ..translate(x, y)
        ..scale(sx, sy)
        ..drawPath(_corner(reach, out), fill)
        ..restore();
    }

    if (size.width < 200 || size.height < 60) return;
    for (final (y, dir) in [(0.0, -1.0), (size.height, 1.0)]) {
      canvas
        ..save()
        ..translate(size.width / 2, y)
        ..scale(1, dir)
        ..drawPath(_spear, fill)
        ..restore();
    }
  }

  /// Punta diagonal hacia afuera con dos espinas pegadas a los lados.
  static Path _corner(double r, double out) => Path()
    ..moveTo(-out, -out)
    ..quadraticBezierTo(out * 0.4, -out * 0.1, r, 0)
    ..quadraticBezierTo(r * 0.45, 1, r * 0.38, r * 0.38)
    ..quadraticBezierTo(1, r * 0.45, 0, r)
    ..quadraticBezierTo(-out * 0.1, out * 0.4, -out, -out)
    ..close();

  /// Dibujada hacia +y.
  static final Path _spear = Path()
    ..moveTo(-26, 0)
    ..quadraticBezierTo(-10, 0, -8, 4)
    ..quadraticBezierTo(-5, 1, -3, 2)
    ..quadraticBezierTo(-1, 4, 0, 8)
    ..quadraticBezierTo(1, 4, 3, 2)
    ..quadraticBezierTo(5, 1, 8, 4)
    ..quadraticBezierTo(10, 0, 26, 0)
    ..close();

  @override
  bool shouldRepaint(covariant ThornFrame old) => old.color != color;
}
