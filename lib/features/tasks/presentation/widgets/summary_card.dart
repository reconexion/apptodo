import 'package:flutter/material.dart';

import '../../../../core/kaomoji/kanji.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/settings/cat_place.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/gloss.dart';
import '../../../../core/widgets/ui_kit.dart';
import 'ascii_cat.dart';
import 'wii/star_buddy.dart';

/// Resumen de todo: tareas que faltan, avance, misiones y categorias.
class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.pending,
    required this.total,
    required this.missions,
    required this.categories,
    required this.kaomoji,
    required this.onKaomoji,
    required this.place,
    required this.catMoves,
    this.catSpeed = 1,
    this.showKaomoji = true,
    this.showCat = true,
    this.showStats = true,
  });

  final int pending;
  final int total;

  /// Misiones sin completar.
  final int missions;

  /// Categorias con algo pendiente.
  final int categories;

  final String kaomoji;

  /// Tocar el kaomoji lo cambia.
  final VoidCallback onKaomoji;

  /// Donde anda el gato.
  final CatPlace place;
  final bool catMoves;
  final int catSpeed;

  final bool showKaomoji;
  final bool showCat;
  final bool showStats;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final t = context.t;
    final wii = isWii(context);
    final done = total - pending;
    final ratio = total == 0 ? 0.0 : done / total;
    final caption = switch (pending) {
      0 => 'display_ready',
      1 => 'display_one_pending',
      _ => 'display_many_pending',
    };

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text(
              '$pending',
              style: uiText(c, 60, color: c.displayInk).copyWith(
                height: 1,
                shadows: wii ? null : [Shadow(color: c.glow, blurRadius: 14)],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.t(caption), style: uiText(c, 21, color: c.displayInk)),
                  if (showKaomoji) const SizedBox(height: 4),
                  if (showKaomoji)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onKaomoji,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          kaomoji,
                          style: TextStyle(
                            fontFamilyFallback: const ['Noto Sans CJK JP'],
                            fontSize: 18,
                            color: c.displayTick,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (wii && !c.flat && !c.xbox && !c.framed)
              StarBuddy(color: c.mascot, size: 56),
          ],
        ),
        const SizedBox(height: 10),
        if (showCat)
          AsciiCat(
            speed: catSpeed,
            place: place,
            moving: catMoves,
            done: done,
            asleep: pending == 0,
            color: c.displayInk,
            sceneColor: c.displayTick,
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: UiMeter(ratio: ratio, height: 8)),
            const SizedBox(width: 10),
            Text(
              '${(ratio * 100).round()}%',
              style: uiText(c, 18, color: c.displayInk),
            ),
          ],
        ),
        if (showStats) const SizedBox(height: 14),
        if (showStats)
          Row(
            children: [
              _Stat('任', missions, t.t('stat_missions')),
              const SizedBox(width: 8),
              _Stat('類', categories, t.t('stat_categories')),
              const SizedBox(width: 8),
              _Stat('済', done, t.t('stat_done')),
            ],
          ),
      ],
    );

    const padding = EdgeInsets.fromLTRB(18, 14, 18, 16);
    if (wii) {
      return Gloss(
        radius: 22,
        top: c.glassTop,
        bottom: c.glass,
        border: c.glassEdge,
        padding: padding,
        child: body,
      );
    }
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.glassEdge),
        color: c.glass,
      ),
      child: body,
    );
  }
}

/// Dato chico: kanji y numero arriba, que cuenta abajo.
class _Stat extends StatelessWidget {
  const _Stat(this.kanji, this.value, this.label);

  final String kanji;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;

    return Expanded(
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Kanji(kanji, size: 16, color: c.displayTick),
                const SizedBox(width: 6),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$value',
                      style: uiText(c, 25, color: c.displayInk),
                    ),
                  ),
                ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: uiText(c, 17, color: c.displayTick)),
            ),
          ],
        ),
      ),
    );
  }
}
