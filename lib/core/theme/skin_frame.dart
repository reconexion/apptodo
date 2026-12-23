import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Fondo y contorno de una pieza segun [AppPalette.skin].
class SkinFrame extends CustomPainter {
  const SkinFrame(this.c, this.top, this.bottom, this.line);

  final AppPalette c;
  final Color top;
  final Color bottom;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    switch (c.skin) {
      case Skin.none:
        break;
      case Skin.bevel:
        _bevel(canvas, size);
      case Skin.cyber:
        _cyber(canvas, size);
      case Skin.paper:
        _paper(canvas, size);
    }
  }

  /// Relieve de ventana vieja: luz arriba a la izquierda, sombra abajo.
  void _bevel(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = bottom);
    void corner(double inset, double thick, Color light, Color dark) {
      final a = inset;
      final b = inset + thick;
      final l = Paint()..color = light;
      final d = Paint()..color = dark;
      canvas
        ..drawRect(Rect.fromLTRB(a, h - b, w - a, h - a), d)
        ..drawRect(Rect.fromLTRB(w - b, a, w - a, h - a), d)
        ..drawRect(Rect.fromLTRB(a, a, w - b, b), l)
        ..drawRect(Rect.fromLTRB(a, a, b, h - b), l);
    }

    corner(0, 1.2, c.sheen, Colors.black);
    corner(1.2, 1.2, Color.lerp(bottom, c.sheen, 0.4)!, c.edge);
  }

  /// Placa con dos esquinas cortadas y marcas de neon.
  void _cyber(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cut = math.min(size.shortestSide * 0.28, 16.0);
    final path = Path()
      ..moveTo(cut, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h - cut)
      ..lineTo(w - cut, h)
      ..lineTo(0, h)
      ..lineTo(0, cut)
      ..close();
    canvas
      ..drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [top, bottom],
          ).createShader(Offset.zero & size),
      )
      ..drawPath(
        path,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
    if (w < 120) return;
    final neon = Paint()
      ..color = c.accent
      ..strokeWidth = 3;
    canvas
      ..drawLine(Offset(0, cut), Offset(cut, 0), neon)
      ..drawLine(Offset(w - cut, h), Offset(w, h - cut), neon)
      ..drawLine(Offset(cut, 0), Offset(cut + w * 0.16, 0), neon);
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromLTWH(w - cut - 14 - i * 9, h - 1.5, 5, 3),
        Paint()..color = c.wave,
      );
    }
  }

  /// Rectangulo trazado a mano, con dos pasadas de pluma. El temblor sale
  /// del tamano, asi que no cambia entre cuadros.
  void _paper(Canvas canvas, Size size) {
    final rnd = math.Random(size.width.round() * 31 + size.height.round());
    double j(double amount) => (rnd.nextDouble() - 0.5) * 2 * amount;

    Path stroke(double wobble) {
      final w = size.width;
      final h = size.height;
      final p = [
        Offset(j(wobble), j(wobble)),
        Offset(w + j(wobble), j(wobble)),
        Offset(w + j(wobble), h + j(wobble)),
        Offset(j(wobble), h + j(wobble)),
      ];
      final path = Path()..moveTo(p[0].dx, p[0].dy);
      for (var i = 1; i <= 4; i++) {
        final to = p[i % 4];
        final mid = Offset.lerp(p[i - 1], to, 0.5)!;
        path.quadraticBezierTo(
          mid.dx + j(wobble),
          mid.dy + j(wobble),
          to.dx,
          to.dy,
        );
      }
      return path..close();
    }

    final first = stroke(2);
    final pen = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.4;
    canvas
      ..drawPath(first, Paint()..color = bottom)
      ..drawPath(first, pen)
      ..drawPath(
        stroke(3),
        pen
          ..strokeWidth = 0.8
          ..color = line.withValues(alpha: 0.6),
      );
  }

  @override
  bool shouldRepaint(covariant SkinFrame old) =>
      old.c != c || old.top != top || old.bottom != bottom || old.line != line;
}
