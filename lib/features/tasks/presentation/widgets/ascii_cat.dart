import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../../core/settings/cat_place.dart';
import 'ascii_scene.dart';

/// Gato ASCII que pasea por [place]. Se alegra cuando sube [done] o llega
/// a un lugar nuevo, y se duerme si no queda nada por hacer.
class AsciiCat extends StatefulWidget {
  const AsciiCat({
    super.key,
    required this.place,
    required this.done,
    required this.asleep,
    required this.moving,
    required this.color,
    required this.sceneColor,
  });

  final CatPlace place;
  final int done;
  final bool asleep;
  final bool moving;
  final Color color;
  final Color sceneColor;

  @override
  State<AsciiCat> createState() => _AsciiCatState();
}

class _AsciiCatState extends State<AsciiCat>
    with SingleTickerProviderStateMixin {
  static const _stepMs = 190;
  static const _fontSize = 16.0;

  late final Ticker _ticker = createTicker(_onTick);

  /// Pasos acumulados antes de la ultima pausa.
  int _base = 0;
  int _step = 4;
  int _happyUntil = -1;

  /// Solo se redibuja al cambiar de cuadro, unas 5 veces por segundo.
  void _onTick(Duration elapsed) {
    final step = _base + elapsed.inMilliseconds ~/ _stepMs;
    if (step != _step) setState(() => _step = step);
  }

  void _sync() {
    if (widget.moving == _ticker.isActive) return;
    if (widget.moving) {
      _base = _step;
      _ticker.start();
    } else {
      _ticker.stop();
    }
  }

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant AsciiCat old) {
    super.didUpdateWidget(old);
    if (widget.place != old.place) {
      _happyUntil = _step + 30;
    } else if (widget.done > old.done) {
      _happyUntil = _step + 12;
    }
    _sync();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, box) {
          // VT323 es monoespaciada: cada letra mide 0.4 del tamano.
          final cols = box.maxWidth ~/ (_fontSize * 0.4);
          final grid = drawScene(
            widget.place,
            cols,
            _step,
            asleep: widget.asleep,
            happy: widget.moving && _step < _happyUntil,
          );
          return Text.rich(
            TextSpan(
              children: [
                for (final (text, cat) in grid.runs)
                  TextSpan(
                    text: text,
                    style: cat ? TextStyle(color: widget.color) : null,
                  ),
              ],
            ),
            style: TextStyle(
              fontFamily: 'VT323',
              fontSize: _fontSize,
              fontWeight: FontWeight.w400,
              height: 0.95,
              letterSpacing: 0,
              color: widget.sceneColor,
            ),
            softWrap: false,
            overflow: TextOverflow.clip,
            textScaler: TextScaler.noScaling,
          );
        },
      ),
    ),
  );
}
