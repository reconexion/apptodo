import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme.dart';

/// Carcasa del aparato: degradado y grano de escaneo.
class Chassis extends StatelessWidget {
  const Chassis({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.panelLight, c.panel, c.panelDark],
          stops: const [0.0, 0.38, 1.0],
        ),
      ),
      child: CustomPaint(
        foregroundPainter: _ScanlinePainter(c.scanline),
        child: child,
      ),
    );
  }
}

class _ScanlinePainter extends CustomPainter {
  _ScanlinePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var y = 0.0; y < size.height; y += 3) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScanlinePainter oldDelegate) =>
      oldDelegate.color != color;
}
