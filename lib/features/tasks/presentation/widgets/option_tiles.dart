import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/options.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui_kit.dart';
import 'category_bar.dart';

/// Interruptor de un [Flag].
class FlagTile extends StatelessWidget {
  const FlagTile(this.flag, {super.key});

  final Flag flag;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final settings = context.watch<AppSettings>();
    final on = settings.on(flag);

    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => settings.setFlag(flag, !on),
        child: Row(
          children: [
            Expanded(
              child: Text(
                context.t.t('opt_${flag.name}'),
                style: uiText(c, 20),
              ),
            ),
            const SizedBox(width: 12),
            Switch(
              value: on,
              onChanged: (v) => settings.setFlag(flag, v),
              activeThumbColor: c.onAccent,
              activeTrackColor: c.accent,
              inactiveThumbColor: c.inkFaint,
              inactiveTrackColor: c.field,
              trackOutlineColor: WidgetStatePropertyAll(
                on ? c.accentDark : c.edge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opciones de un [Pick], con su titulo.
class PickTile extends StatelessWidget {
  const PickTile(this.pick, {super.key, this.colors});

  final Pick pick;

  /// Color de cada opcion, si lo que se elige es un color.
  final List<Color>? colors;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final settings = context.watch<AppSettings>();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.t('opt_${pick.name}'), style: uiText(context.palette, 20)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, value) in pick.choices.indexed)
                CategoryChip(
                  name: pick.label(t, value),
                  color: colors?[i].toARGB32(),
                  active: settings.pick(pick) == value,
                  onTap: () => settings.setPick(pick, value),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
