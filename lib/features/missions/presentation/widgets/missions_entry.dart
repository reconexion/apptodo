import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/gloss.dart';
import '../viewmodels/missions_view_model.dart';
import '../../../../core/widgets/ui_kit.dart';
import 'missions_sheet.dart';

/// Acceso a misiones en la pantalla principal: resume cuantas hay y
/// muestra la mision activa mas avanzada con su barra.
class MissionsEntry extends StatelessWidget {
  const MissionsEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final t = context.t;
    final vm = context.watch<MissionsViewModel>();
    final wii = isWii(context);

    final active = vm.active..sort((a, b) => b.ratio.compareTo(a.ratio));
    final top = active.isEmpty ? null : active.first;

    final subtitle = !vm.hasMissions
        ? t.t('missions_entry_none')
        : t.t('missions_entry_summary', {
            'active': active.length,
            'done': vm.completedCount,
          });

    final icon = Icon(Icons.flag_rounded, color: c.accent, size: 26);

    final body = Row(
      children: [
        icon,
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(t.t('missions_entry'), style: uiText(c, 22)),
              const SizedBox(height: 2),
              Text(
                top == null
                    ? subtitle
                    : '${top.mission.title} · ${t.t('mission_progress', {'done': top.done, 'total': top.total})}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: uiText(c, 17, color: c.inkDim),
              ),
              if (top != null) ...[
                const SizedBox(height: 6),
                UiMeter(ratio: top.ratio, height: 8),
              ],
            ],
          ),
        ),
        const SizedBox(width: 6),
        Icon(Icons.chevron_right, color: c.inkFaint, size: 28),
      ],
    );

    final panel = UiPanel(
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
      child: body,
    );

    if (wii) {
      return Pressable(
        pressedScale: 0.97,
        onTap: () => showMissionsSheet(context),
        child: panel,
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => showMissionsSheet(context),
      child: panel,
    );
  }
}
