import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/gloss.dart';

/// Fondo gotico: papel blanco con castillos en ruinas abajo, enredaderas de
/// espinas a los lados y globos aerostaticos negros que cruzan despacio.
class GothicBackdrop extends StatefulWidget {
  const GothicBackdrop({super.key, required this.child});

  final Widget child;

  @override
  State<GothicBackdrop> createState() => _GothicBackdropState();
}

class _GothicBackdropState extends State<GothicBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 90),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _drift.stop();
    } else if (!_drift.isAnimating) {
      _drift.repeat();
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;

    return ColoredBox(
      color: c.panel,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(painter: _BalloonsPainter(c, _drift)),
          ),
          RepaintBoundary(child: CustomPaint(painter: _RuinsPainter(c))),
          widget.child,
        ],
      ),
    );
  }
}

class _BalloonsPainter extends CustomPainter {
  _BalloonsPainter(this.c, this.drift) : super(repaint: drift);

  final AppPalette c;
  final Animation<double> drift;

  /// Lugar inicial, altura, radio (sobre el ancho) y vueltas por ciclo.
  static const _balloons = [
    (0.80, 0.17, 0.105, 1),
    (0.12, 0.44, 0.075, 1),
    (0.55, 0.60, 0.050, 2),
    (0.36, 0.09, 0.035, 2),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    for (final (i, (x, y, r, laps)) in _balloons.indexed) {
      final radius = size.width * r;
      final way = size.width + radius * 4;
      final travel = (x + drift.value * laps) % 1.0;
      final bob = math.sin((drift.value * 6 + i * 0.3) * 2 * math.pi);
      _balloon(
        canvas,
        Offset(travel * way - radius * 2, size.height * y + bob * 7),
        radius,
        // Los chicos estan mas lejos: mas claros.
        i < 2 ? c.ink : const Color(0xFF8A8A8A),
      );
    }
  }

  void _balloon(Canvas canvas, Offset o, double r, Color color) {
    canvas
      ..save()
      ..translate(o.dx, o.dy)
      ..scale(r);
    final fill = Paint()..color = color;
    final light = Paint()
      ..color = c.panel
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.045;
    final rope = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.05;

    canvas.drawPath(
      Path()
        ..moveTo(-0.24, 1.35)
        ..cubicTo(-0.5, 0.85, -1, 0.55, -1, 0)
        ..cubicTo(-1, -1.3, 1, -1.3, 1, 0)
        ..cubicTo(1, 0.55, 0.5, 0.85, 0.24, 1.35)
        ..close(),
      fill,
    );
    // Gajos.
    for (final k in const [0.0, 0.5]) {
      for (final s in k == 0 ? const [1.0] : const [-1.0, 1.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(0, -0.97)
            ..cubicTo(k * s * 1.3, -0.7, k * s * 1.3, 0.5, k * s * 0.25, 1.33),
          light,
        );
      }
    }
    // Picos que cuelgan de la boca, cuerdas y canasta.
    for (final x in const [-0.18, 0.0, 0.18]) {
      canvas.drawPath(
        Path()
          ..moveTo(x - 0.09, 1.33)
          ..lineTo(x + 0.09, 1.33)
          ..lineTo(x, 1.55)
          ..close(),
        fill,
      );
    }
    canvas
      ..drawLine(const Offset(-0.22, 1.35), const Offset(-0.17, 1.85), rope)
      ..drawLine(const Offset(0.22, 1.35), const Offset(0.17, 1.85), rope)
      ..drawPath(
        Path()
          ..moveTo(-0.23, 1.82)
          ..lineTo(0.23, 1.82)
          ..lineTo(0.16, 2.15)
          ..lineTo(-0.16, 2.15)
          ..close(),
        fill,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(covariant _BalloonsPainter old) => old.c != c;
}

/// Panorama de las ruinas, de pie sobre la primera tarjeta: ahi siempre
/// se ven, aunque la lista tape las del fondo.
class GothicSkyline extends StatelessWidget {
  const GothicSkyline({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 136,
    child: CustomPaint(painter: _RuinsPainter(context.palette, strip: true)),
  );
}

class _RuinsPainter extends CustomPainter {
  _RuinsPainter(this.c, {this.strip = false});

  final AppPalette c;

  /// Solo el castillo, a la medida de una franja.
  final bool strip;

  @override
  void paint(Canvas canvas, Size size) {
    if (!strip) {
      canvas.clipRect(Offset.zero & size);
      _vine(canvas, size, 1);
      canvas
        ..save()
        ..translate(size.width, 0)
        ..scale(-1, 1);
      _vine(canvas, size, 4);
      canvas.restore();
    }

    // Las siluetas se dibujan en un cuadro de 100 de ancho, con el suelo
    // en 0. En pantallas anchas no crecen mas.
    final unit = strip ? size.height / 60 : math.min(size.width, 560) / 100;
    void layer(double lift, Color color, void Function(Canvas, Paint) draw) {
      canvas
        ..save()
        ..translate((size.width - unit * 100) / 2, size.height - lift * unit)
        ..scale(unit);
      draw(canvas, Paint()..color = color);
      canvas.restore();
    }

    layer(strip ? 6 : 22, c.waveSoft, _farCastle);
    if (!strip) layer(12, c.wave, _ridge);
    layer(0, c.ink, _castle);
  }

  /// Tallo con espinas por la orilla izquierda.
  void _vine(Canvas canvas, Size size, int seed) {
    final rnd = math.Random(seed);
    final paint = Paint()..color = c.ink;
    double x(double y) => 3 + math.sin(y / 46 + seed) * 3;
    final stem = Path()..moveTo(x(0), 0);
    for (var y = 0.0; y <= size.height; y += 8) {
      stem.lineTo(x(y), y);
    }
    canvas.drawPath(
      stem,
      Paint()
        ..color = c.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (var y = 12.0; y < size.height; y += 16 + rnd.nextInt(16)) {
      final len = 6.0 + rnd.nextInt(5);
      final tip = rnd.nextBool() ? -8.0 : 8.0;
      canvas.drawPath(
        Path()
          ..moveTo(x(y), y - 4)
          ..quadraticBezierTo(x(y) + 2, y, x(y) + len, y + tip)
          ..quadraticBezierTo(x(y) + 1, y + 3, x(y), y + 4)
          ..close(),
        paint,
      );
    }
  }

  static void _poly(Canvas canvas, Paint p, List<double> xy) {
    final path = Path()..moveTo(xy[0], xy[1]);
    for (var i = 2; i < xy.length; i += 2) {
      path.lineTo(xy[i], xy[i + 1]);
    }
    canvas.drawPath(path..close(), p);
  }

  /// Torre con techo de aguja y cruz.
  static void _spire(
    Canvas canvas,
    Paint p,
    double x,
    double w,
    double wall,
    double tip,
  ) {
    canvas.drawRect(Rect.fromLTRB(x - w / 2, -wall, x + w / 2, 2), p);
    canvas.drawPath(
      Path()
        ..moveTo(x - w * 0.72, -wall)
        ..quadraticBezierTo(x - w * 0.12, -wall - (tip - wall) * 0.35, x, -tip)
        ..quadraticBezierTo(
          x + w * 0.12,
          -wall - (tip - wall) * 0.35,
          x + w * 0.72,
          -wall,
        )
        ..close(),
      p,
    );
    canvas
      ..drawRect(Rect.fromLTRB(x - 0.2, -tip - 2.6, x + 0.2, -tip + 1), p)
      ..drawRect(Rect.fromLTRB(x - 0.9, -tip - 1.8, x + 0.9, -tip - 1.4), p);
  }

  /// Ventana en ojiva.
  static void _window(Canvas canvas, Paint p, double x, double y, double w) {
    canvas.drawPath(
      Path()
        ..moveTo(x - w / 2, y)
        ..lineTo(x - w / 2, y - w * 1.3)
        ..quadraticBezierTo(x - w / 2, y - w * 2, x, y - w * 2.6)
        ..quadraticBezierTo(x + w / 2, y - w * 2, x + w / 2, y - w * 1.3)
        ..lineTo(x + w / 2, y)
        ..close(),
      p,
    );
  }

  void _farCastle(Canvas canvas, Paint p) {
    _spire(canvas, p, 58, 5, 20, 36);
    _spire(canvas, p, 67, 7, 26, 47);
    _spire(canvas, p, 76, 4, 17, 30);
    // Muralla rota.
    _poly(canvas, p, [
      50, 30, 50, -9, 52, -9, 52, -11, 54, -11, 54, -9, 60, -9, 62, -12, //
      80, -12, 80, -8, 83, -9, 85, -4, 89, -5, 92, 30,
    ]);
  }

  void _ridge(Canvas canvas, Paint p) {
    canvas.drawPath(
      Path()
        ..moveTo(-60, 20)
        ..lineTo(-60, -6)
        ..quadraticBezierTo(-20, -4, 0, -8)
        ..quadraticBezierTo(18, -14, 36, -8)
        ..quadraticBezierTo(70, 0, 100, -7)
        ..lineTo(160, -4)
        ..lineTo(160, 20)
        ..close(),
      p,
    );
    // Arcos de un acueducto caido.
    for (final x in const [38.0, 45.0, 52.0]) {
      canvas.drawRect(Rect.fromLTRB(x, -16, x + 1.6, 0), p);
    }
    _poly(canvas, p, [37, -15, 37, -18, 48, -18, 50, -16.5, 47, -15]);
  }

  void _castle(Canvas canvas, Paint p) {
    final hole = Paint()..color = c.panel;

    // Colina.
    canvas.drawPath(
      Path()
        ..moveTo(strip ? -20 : -60, 2)
        ..lineTo(strip ? -20 : -60, strip ? 0 : -5)
        ..quadraticBezierTo(-10, -9, 14, -11)
        ..quadraticBezierTo(38, -11, 54, -5)
        ..quadraticBezierTo(76, -1, 100, -8)
        ..lineTo(strip ? 120 : 160, strip ? 0 : -4)
        ..lineTo(strip ? 120 : 160, 2)
        ..close(),
      p,
    );

    // Torre entera, torre partida y nave sin techo.
    _spire(canvas, p, 10, 7, 32, 56);
    _spire(canvas, p, 16.5, 3.6, 24, 39);
    _poly(canvas, p, [
      18, 0, 18, -22, 21, -21, 22, -24, 25, -19, 28, -20, 29, -15, 31, -16, //
      32, -28, 34, -27, 34.6, -31, 36.4, -29, 37.2, -34, 39, -26, 40, -27, //
      40, 0,
    ]);
    _poly(canvas, p, [40, 0, 40, -13, 43, -14, 45, -10, 48, -10, 51, 0]);
    _window(canvas, hole, 10, -25, 1.8);
    _window(canvas, hole, 10, -17, 1.4);
    _window(canvas, hole, 22.6, -13, 2.6);
    _window(canvas, hole, 27, -12, 2);
    _window(canvas, hole, 35.8, -20, 1.6);

    // Arbol seco.
    final branch = Paint()
      ..color = p.color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    void limb(double w, List<double> v) => canvas.drawPath(
      Path()
        ..moveTo(v[0], v[1])
        ..quadraticBezierTo(v[2], v[3], v[4], v[5]),
      branch..strokeWidth = w,
    );
    limb(1.7, [88, -4, 89, -14, 86, -22]);
    limb(0.9, [87.8, -15, 92, -18, 93, -26]);
    limb(0.9, [86, -22, 83, -25, 83.5, -32]);
    limb(0.7, [86, -22, 89, -25, 88, -31]);
    limb(0.6, [92, -20, 95, -21, 97, -25]);
    limb(0.6, [87.6, -17, 82, -19, 79, -24]);
    limb(0.4, [83.5, -28, 81, -30, 80.5, -34]);

    // Cruces.
    for (final (x, h) in const [(60.0, 5.0), (66.0, 4.0), (72.0, 5.5)]) {
      final base = -2.5;
      canvas
        ..drawRect(Rect.fromLTRB(x - 0.4, base - h, x + 0.4, 0), p)
        ..drawRect(
          Rect.fromLTRB(
            x - 1.4,
            base - h * 0.75,
            x + 1.4,
            base - h * 0.75 + 0.8,
          ),
          p,
        );
    }
    // Murcielagos.
    for (final (x, y, s) in const [
      (44.0, -44.0, 1.0),
      (51.0, -38.0, 0.7),
      (30.0, -47.0, 0.8),
    ]) {
      canvas
        ..save()
        ..translate(x, y)
        ..scale(s)
        ..drawPath(
          Path()
            ..moveTo(0, 0.8)
            ..quadraticBezierTo(-1, -0.4, -1.8, 0.7)
            ..quadraticBezierTo(-2.6, -0.2, -4, 0.4)
            ..quadraticBezierTo(-2.8, -1.8, -0.6, -0.8)
            ..lineTo(-0.4, -1.4)
            ..lineTo(0, -1)
            ..lineTo(0.4, -1.4)
            ..lineTo(0.6, -0.8)
            ..quadraticBezierTo(2.8, -1.8, 4, 0.4)
            ..quadraticBezierTo(2.6, -0.2, 1.8, 0.7)
            ..quadraticBezierTo(1, -0.4, 0, 0.8)
            ..close(),
          p,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(covariant _RuinsPainter old) => old.c != c;
}
