import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/gloss.dart';
import '../pages/mission_editor_page.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/options.dart';
import '../../../tasks/domain/entities/task.dart';
import '../../../tasks/presentation/viewmodels/tasks_view_model.dart';
import '../viewmodels/focus_mode.dart';
import '../viewmodels/missions_view_model.dart';
import '../../../../core/widgets/ui_kit.dart';

/// Lista de misiones, desde abajo. Tocar una muestra sus tareas.
Future<void> showMissionsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const MissionsSheet(),
  );
}

class MissionsSheet extends StatefulWidget {
  const MissionsSheet({super.key});

  @override
  State<MissionsSheet> createState() => _MissionsSheetState();
}

class _MissionsSheetState extends State<MissionsSheet> {
  String _message = '';
  bool _error = false;

  /// Orden al abrir: marcar tareas no debe mover las tarjetas de lugar.
  late final List<int> _order;

  /// Mision con sus tareas a la vista.
  int? _open;

  @override
  void initState() {
    super.initState();
    // Activas primero, completadas al final.
    final list = context.read<MissionsViewModel>().missions
      ..sort((a, b) {
        if (a.complete != b.complete) return a.complete ? 1 : -1;
        return b.ratio.compareTo(a.ratio);
      });
    _order = [for (final p in list) p.mission.id];
    _open =
        context.read<FocusMode>().missionId ??
        list.where((p) => !p.complete).firstOrNull?.mission.id;
  }

  void _say(String text, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _message = text;
      _error = error;
    });
  }

  Future<void> _export() async {
    final t = context.t;
    final text = context.read<MissionsViewModel>().exportMissions();
    await Clipboard.setData(ClipboardData(text: text));
    _say(t.t('msg_missions_copied'));
  }

  Future<void> _import() async {
    final t = context.t;
    final vm = context.read<MissionsViewModel>();
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    try {
      final r = await vm.import(data?.text ?? '', missionsOnly: true);
      _say(
        t.t('msg_missions_imported', {
          'missions': r.missions,
          'added': r.added,
        }),
      );
    } on FormatException {
      _say(t.t('msg_no_missions_text'), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final t = context.t;
    final vm = context.watch<MissionsViewModel>();
    // Las nuevas dan -1 y quedan arriba.
    final list = vm.missions
      ..sort(
        (a, b) => _order
            .indexOf(a.mission.id)
            .compareTo(_order.indexOf(b.mission.id)),
      );

    return UiSheet(
      title: t.t('missions_entry'),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          UiButton(
            label: t.t('missions_new'),
            icon: Icons.add_rounded,
            onTap: () => openMissionEditor(context),
          ),
          const SizedBox(height: 16),
          if (list.isEmpty) _Empty(),
          for (final p in list) ...[
            _MissionCard(
              progress: p,
              open: _open == p.mission.id,
              onTap: () => setState(
                () => _open = _open == p.mission.id ? null : p.mission.id,
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              if (list.isNotEmpty) ...[
                Expanded(
                  child: UiButton(
                    secondary: true,
                    label: t.t('missions_export'),
                    icon: Icons.copy_rounded,
                    onTap: _export,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: UiButton(
                  secondary: true,
                  label: t.t('missions_import'),
                  icon: Icons.content_paste_rounded,
                  onTap: _import,
                ),
              ),
            ],
          ),
          if (_message.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _message,
              textAlign: TextAlign.center,
              style: uiText(c, 18, color: _error ? c.danger : c.inkDim),
            ),
          ],
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final t = context.t;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: UiPanel(
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 18),
        child: Column(
          children: [
            Icon(Icons.outlined_flag_rounded, size: 34, color: c.inkFaint),
            const SizedBox(height: 6),
            Text(
              t.t('missions_empty_title'),
              textAlign: TextAlign.center,
              style: uiText(c, 20, color: c.inkDim),
            ),
            const SizedBox(height: 4),
            Text(
              t.t('missions_empty_subtitle'),
              textAlign: TextAlign.center,
              style: uiText(c, 16, color: c.inkFaint),
            ),
          ],
        ),
      ),
    );
  }
}

class _MissionCard extends StatelessWidget {
  const _MissionCard({
    required this.progress,
    required this.open,
    required this.onTap,
  });

  final MissionProgress progress;

  /// Muestra sus tareas y las acciones.
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final t = context.t;
    final m = progress.mission;
    final done = progress.complete;

    final card = UiPanel(
      highlight: done,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  done ? Icons.emoji_events_rounded : Icons.flag_rounded,
                  size: 22,
                  color: done ? c.accent : c.inkFaint,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(m.title, style: uiText(c, 21))),
              if (done) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: c.accent,
                    borderRadius: BorderRadius.circular(
                      isWii(context) ? 10 : 4,
                    ),
                  ),
                  child: Text(
                    t.t('mission_done_badge'),
                    style: TextStyle(
                      fontFamily: AppFonts.display,
                      fontSize: AppFonts.ds(9),
                      fontWeight: FontWeight.w800,
                      letterSpacing: AppFonts.track(1.6),
                      color: c.onAccent,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Icon(
                open ? Icons.expand_less : Icons.expand_more,
                color: c.inkFaint,
              ),
            ],
          ),
          if (m.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              m.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: uiText(c, 16, color: c.inkDim),
            ),
          ],
          const SizedBox(height: 10),
          UiMeter(ratio: progress.ratio),
          const SizedBox(height: 6),
          Text(
            t.t('mission_progress', {
              'done': progress.done,
              'total': progress.total,
            }),
            style: uiText(c, 15, color: c.inkFaint),
          ),
          if (open) ..._details(context),
        ],
      ),
    );

    return isWii(context)
        ? Pressable(pressedScale: 0.97, onTap: onTap, child: card)
        : GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: card,
          );
  }

  List<Widget> _details(BuildContext context) {
    final c = context.palette;
    final t = context.t;
    final pending = progress.pending;
    final focus = context.watch<FocusMode>();
    final focused = focus.now != null && focus.missionId == progress.mission.id;

    return [
      const SizedBox(height: 12),
      if (pending.isNotEmpty) ...[
        Text(t.t('mission_pending'), style: uiText(c, 18, color: c.inkDim)),
        const SizedBox(height: 2),
      ],
      for (final task in [...pending, ...progress.tasks.where((t) => t.done)])
        _TaskRow(task),
      const SizedBox(height: 10),
      if (pending.isNotEmpty &&
          context.watch<AppSettings>().on(Flag.focus)) ...[
        UiButton(
          label: t.t(focused ? 'focus_active' : 'focus_start'),
          icon: Icons.center_focus_strong_rounded,
          onTap: () {
            if (!focused) focus.startMission(progress.mission.id);
            Navigator.of(context).pop();
          },
        ),
        const SizedBox(height: 10),
      ],
      UiButton(
        secondary: true,
        label: t.t('mission_edit'),
        icon: Icons.edit_rounded,
        onTap: () => openMissionEditor(context, missionId: progress.mission.id),
      ),
    ];
  }
}

/// Tarea dentro de una mision; tocarla la marca.
class _TaskRow extends StatelessWidget {
  const _TaskRow(this.task);

  final Task task;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;

    return MergeSemantics(
      child: Semantics(
        button: true,
        checked: task.done,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => context.read<TasksViewModel>().toggle(task.id),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              children: [
                Icon(
                  task.done
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 22,
                  color: task.done ? c.accent : c.inkDim,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      task.text,
                      style:
                          uiText(
                            c,
                            19,
                            color: task.done ? c.inkFaint : c.ink,
                          ).copyWith(
                            decoration: task.done
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                            decorationColor: c.inkFaint,
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
