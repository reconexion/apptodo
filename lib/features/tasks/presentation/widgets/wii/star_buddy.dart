import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/theme/gloss.dart';

/// Estrellita translucida con ojos: flota, parpadea y salta al tocarla.
class StarBuddy extends StatefulWidget {
  const StarBuddy({super.key, required this.color, required this.size});

  final Color color;
  final double size;

  @override
  State<StarBuddy> createState() => _StarBuddyState();
}

class _StarBuddyState extends State<StarBuddy> with TickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );
  late final AnimationController _jump = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _float.stop();
      _blink.stop();
    } else {
      _float.repeat();
      _blink.repeat();
    }
  }

  @override
  void dispose() {
    _float.dispose();
    _blink.dispose();
    _jump.dispose();
    super.dispose();
  }

  void _poke() {
    HapticFeedback.lightImpact();
    _jump.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;

    return GestureDetector(
      onTap: _poke,
      child: AnimatedBuilder(
        animation: Listenable.merge([_float, _blink, _jump]),
        builder: (context, _) {
          final f = _float.value * 2 * math.pi;
          final j = _jump.value;
          final jumpY = -math.sin(j * math.pi) * 22;
          final bob = math.sin(f) * 4;
          final spin = Curves.easeInOutBack.transform(j);
          final tilt = math.sin(f * 0.5) * 0.06;

          // Parpadeo: ojos aplastados un instante cerca del final del ciclo.
          final b = _blink.value;
          final eyeScale = (b > 0.94 && b < 0.99) ? 0.15 : 1.0;

          final eye = Transform.scale(
            scaleY: eyeScale,
            child: Container(
              width: size * 0.07,
              height: size * 0.17,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(size),
              ),
            ),
          );

          return Transform.translate(
            offset: Offset(0, bob + jumpY),
            child: Transform.rotate(
              angle: tilt + spin * 2 * math.pi,
              child: SizedBox(
                width: size,
                height: size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.star_rounded,
                      size: size,
                      color: widget.color.withValues(alpha: 0.5),
                    ),
                    Padding(
                      padding: EdgeInsets.only(top: size * 0.06),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          eye,
                          SizedBox(width: size * 0.09),
                          eye,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
