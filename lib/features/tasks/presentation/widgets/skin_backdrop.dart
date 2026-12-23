import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_theme.dart';
import 'still.dart';

/// Fondo de los estilos con [Skin]: escritorio viejo, ciudad de neon u hoja
/// de cuaderno.
class SkinBackdrop extends StatefulWidget {
  const SkinBackdrop({super.key, required this.child});

  final Widget child;

  @override
  State<SkinBackdrop> createState() => _SkinBackdropState();
}

class _SkinBackdropState extends State<SkinBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Solo la rejilla de neon se mueve.
    if (context.palette.skin != Skin.cyber || backdropStill(context)) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: switch (c.skin) {
              Skin.cyber => _NeonCityPainter(c, _loop),
              Skin.paper => _NotebookPainter(c),
              _ => _DesktopPainter(c),
            },
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// Color liso con trama de puntos.
class _DesktopPainter extends CustomPainter {
  _DesktopPainter(this.c);

  final AppPalette c;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = c.wave);
    final dot = Paint()..color = c.waveSoft;
    for (var y = 0.0; y < size.height; y += 6) {
      for (var x = (y / 6).floor().isEven ? 0.0 : 3.0; x < size.width; x += 6) {
        canvas.drawRect(Rect.fromLTWH(x, y, 1.5, 1.5), dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DesktopPainter old) => old.c != c;
}

/// Edificios al fondo y una rejilla en perspectiva que avanza.
class _NeonCityPainter extends CustomPainter {
  _NeonCityPainter(this.c, this.loop) : super(repaint: loop);

  final AppPalette c;
  final Animation<double> loop;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final w = size.width;
    final h = size.height;
    final horizon = h * 0.72;
    canvas
      ..clipRect(rect)
      ..drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [c.panelDark, c.panel, c.waveSoft, c.panelDark],
            stops: const [0, 0.35, 0.72, 0.73],
          ).createShader(rect),
      );

    final rnd = math.Random(7);
    final wall = Paint()..color = c.panelDark;
    final lit = Paint()..color = c.accent.withValues(alpha: 0.55);
    for (var x = -10.0; x < w;) {
      final bw = 26.0 + rnd.nextInt(34);
      final bh = h * (0.08 + rnd.nextDouble() * 0.26);
      canvas.drawRect(Rect.fromLTWH(x, horizon - bh, bw, bh), wall);
      for (var wy = horizon - bh + 8; wy < horizon - 6; wy += 11) {
        for (var wx = x + 5; wx < x + bw - 6; wx += 9) {
          if (rnd.nextDouble() < 0.28) {
            canvas.drawRect(Rect.fromLTWH(wx, wy, 3.5, 4.5), lit);
          }
        }
      }
      x += bw + rnd.nextInt(8);
    }

    final grid = Paint()
      ..color = c.wave.withValues(alpha: 0.7)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(0, horizon), Offset(w, horizon), grid);
    for (var i = -10; i <= 10; i++) {
      canvas.drawLine(
        Offset(w / 2 + i * w * 0.07, horizon),
        Offset(w / 2 + i * w * 0.42, h),
        grid,
      );
    }
    for (var i = 0; i < 9; i++) {
      final d = (i + loop.value) / 9;
      final y = horizon + (h - horizon) * d * d;
      canvas.drawLine(Offset(0, y), Offset(w, y), grid);
    }
  }

  @override
  bool shouldRepaint(covariant _NeonCityPainter old) => old.c != c;
}

/// Renglones, margen rojo, perforaciones y garabatos en las orillas.
class _NotebookPainter extends CustomPainter {
  _NotebookPainter(this.c);

  final AppPalette c;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = c.panel);
    final rule = Paint()
      ..color = c.stripes
      ..strokeWidth = 1;
    for (var y = 52.0; y < size.height; y += 26) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rule);
    }
    canvas.drawLine(
      const Offset(9, 0),
      Offset(9, size.height),
      Paint()
        ..color = c.danger.withValues(alpha: 0.55)
        ..strokeWidth = 1.3,
    );

    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6;
    final rnd = math.Random(3);
    var kind = 0;
    // Empiezan abajo para no quedar detras del titulo.
    for (var y = 300.0; y < size.height; y += 88) {
      final x = size.width * (0.1 + rnd.nextDouble() * 0.8);
      canvas
        ..save()
        ..translate(x, y)
        ..rotate((rnd.nextDouble() - 0.5) * 0.8);
      pen.color = kind.isEven ? c.wave : c.waveSoft;
      canvas
        ..drawPath(_doodles[kind++ % _doodles.length], pen)
        ..restore();
    }
  }

  static final List<Path> _doodles = [_star, _spiral, _heart, _bolt];

  static Path get _star {
    final path = Path();
    for (var i = 0; i <= 5; i++) {
      final a = -math.pi / 2 + i * 4 * math.pi / 5;
      final p = Offset(math.cos(a), math.sin(a)) * 15;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path;
  }

  static Path get _spiral {
    final path = Path()..moveTo(0, 0);
    for (var a = 0.0; a < 6 * math.pi; a += 0.3) {
      path.lineTo(math.cos(a) * a * 0.8, math.sin(a) * a * 0.8);
    }
    return path;
  }

  static Path get _heart => Path()
    ..moveTo(0, 12)
    ..cubicTo(-22, -4, -10, -18, 0, -6)
    ..cubicTo(10, -18, 22, -4, 0, 12);

  static Path get _bolt => Path()
    ..moveTo(4, -16)
    ..lineTo(-8, 2)
    ..lineTo(1, 2)
    ..lineTo(-4, 16)
    ..lineTo(9, -3)
    ..lineTo(0, -3)
    ..close();

  @override
  bool shouldRepaint(covariant _NotebookPainter old) => old.c != c;
}
