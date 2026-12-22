import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_theme.dart';

/// Fondo de la consola negra de 2001: negro con una esfera verde
/// encendida arriba y anillos que se abren desde ella.
class OrbBackdrop extends StatelessWidget {
  const OrbBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.palette.panel,
    child: CustomPaint(painter: _OrbPainter(context.palette), child: child),
  );
}

class _OrbPainter extends CustomPainter {
  _OrbPainter(this.c);

  final AppPalette c;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final center = Offset(size.width * 0.82, size.height * 0.3);
    final reach = size.longestSide * 0.75;

    canvas.drawCircle(
      center,
      reach,
      Paint()
        ..shader = RadialGradient(
          colors: [
            c.wave.withValues(alpha: 0.6),
            c.waveSoft.withValues(alpha: 0.6),
            c.waveSoft.withValues(alpha: 0),
          ],
          stops: const [0, 0.35, 1],
        ).createShader(Rect.fromCircle(center: center, radius: reach)),
    );

    for (var i = 0; i < 7; i++) {
      final t = i / 7;
      canvas.drawCircle(
        center,
        size.width * (0.22 + 0.17 * i),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = i.isEven ? 1.5 : 8
          ..color = c.accent.withValues(
            alpha: (i.isEven ? 0.3 : 0.07) * (1 - t),
          ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OrbPainter old) => old.c != c;
}
