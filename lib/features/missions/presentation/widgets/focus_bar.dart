import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/gloss.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../../tasks/presentation/viewmodels/tasks_view_model.dart';
import '../viewmodels/focus_mode.dart';
import '../viewmodels/missions_view_model.dart';

/// Barra fija de abajo: dice que se esta haciendo en este momento. Sin nada
/// elegido, invita a elegirlo.
class FocusBar extends StatefulWidget {
  const FocusBar({super.key});

  @override
  State<FocusBar> createState() => _FocusBarState();
}

class _FocusBarState extends State<FocusBar> {
  /// Para que avancen los minutos.
  late final Timer _clock = Timer.periodic(
    const Duration(seconds: 20),
    (_) => setState(() {}),
  );

  @override
  void initState() {
    super.initState();
    _clock;
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  String _elapsed(AppStrings t, DateTime since) {
    final m = DateTime.now().difference(since).inMinutes;
    return m < 60
        ? t.t('focus_minutes', {'m': m})
        : t.t('focus_hours', {'h': m ~/ 60, 'm': m % 60});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final t = context.t;
    final tasks = context.watch<TasksViewModel>();
    context.watch<MissionsViewModel>();
    final focus = context.watch<FocusMode>();
    final now = focus.now;

    if (now == null) {
      return Semantics(
        button: true,
        child: Pressable(
          pressedScale: 0.97,
          onTap: () => showFocusSheet(context),
          child: UiPanel(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.center_focus_weak_rounded, color: c.accent),
                const SizedBox(width: 12),
                Expanded(child: Text(t.t('focus_pick'), style: uiText(c, 20))),
                Icon(Icons.expand_less, color: c.inkFaint),
              ],
            ),
          ),
        ),
      );
    }

    final mission = now.mission;
    final canSkip = mission != null && mission.pending.length > 1;

    return UiPanel(
      highlight: true,
      padding: const EdgeInsets.fromLTRB(10, 8, 6, 10),
      child: Row(
        children: [
          _DoneButton(onTap: () => tasks.toggle(now.task.id)),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => showFocusSheet(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${t.t('focus_now')} · ${_elapsed(t, now.since)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: uiLabel(c),
                  ),
                  const SizedBox(height: 3),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: SizedBox(
                      key: ValueKey(now.task.id),
                      width: double.infinity,
                      child: Text(
                        now.task.text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: uiText(c, 23),
                      ),
                    ),
                  ),
                  if (mission != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.flag_rounded, size: 16, color: c.inkDim),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            mission.mission.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: uiText(c, 17, color: c.inkDim),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${mission.done}/${mission.total}',
                          style: uiText(c, 17, color: c.inkDim),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    UiMeter(ratio: mission.ratio, height: 7),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 2),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: t.t('focus_stop'),
                onPressed: focus.stop,
                icon: Icon(Icons.close_rounded, color: c.inkDim),
              ),
              if (canSkip)
                IconButton(
                  tooltip: t.t('focus_skip'),
                  onPressed: focus.skip,
                  icon: Icon(Icons.skip_next_rounded, color: c.inkDim),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Palomita con un aro que late mientras se trabaja en la tarea.
class _DoneButton extends StatefulWidget {
  const _DoneButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_DoneButton> createState() => _DoneButtonState();
}

class _DoneButtonState extends State<_DoneButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;

    return Semantics(
      button: true,
      label: context.t.t('focus_done'),
      child: Pressable(
        onTap: widget.onTap,
        child: SizedBox(
          width: 52,
          height: 52,
          child: Stack(
            alignment: Alignment.center,
            children: [
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, _) => Container(
                    width: 36 + 16 * _pulse.value,
                    height: 36 + 16 * _pulse.value,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        width: 2,
                        color: c.accent.withValues(alpha: 1 - _pulse.value),
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.accent,
                ),
                child: Icon(Icons.check_rounded, size: 22, color: c.onAccent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Elegir en que enfocarse: misiones activas y luego tareas pendientes.
Future<void> showFocusSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: Colors.transparent,
  isScrollControlled: true,
  builder: (_) => const FocusSheet(),
);

class FocusSheet extends StatelessWidget {
  const FocusSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final t = context.t;
    final focus = context.watch<FocusMode>();
    final now = focus.now;
    // Una mision sin tareas no tiene nada en que enfocarse.
    final missions = context
        .watch<MissionsViewModel>()
        .active
        .where((p) => p.pending.isNotEmpty)
        .toList();
    final tasks = context
        .watch<TasksViewModel>()
        .tasks
        .where((t) => !t.done)
        .toList();

    Widget option({
      required IconData icon,
      required String title,
      String? detail,
      required bool selected,
      required VoidCallback start,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            start();
            Navigator.of(context).pop();
          },
          child: UiPanel(
            highlight: selected,
            child: Row(
              children: [
                Icon(icon, size: 22, color: selected ? c.accent : c.inkFaint),
                const SizedBox(width: 12),
                Expanded(child: Text(title, style: uiText(c, 20))),
                if (detail != null) ...[
                  const SizedBox(width: 8),
                  Text(detail, style: uiText(c, 17, color: c.inkDim)),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    Widget label(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 10),
      child: Text(text, style: uiText(c, 18, color: c.inkDim)),
    );

    // Encabezados y misiones primero; las tareas pueden ser muchas.
    final head = [
      if (missions.isNotEmpty) label(t.t('missions_entry')),
      for (final p in missions)
        option(
          icon: Icons.flag_rounded,
          title: p.mission.title,
          detail: '${p.done}/${p.total}',
          selected: now != null && focus.missionId == p.mission.id,
          start: () => focus.startMission(p.mission.id),
        ),
      if (tasks.isNotEmpty) label(t.t('focus_tasks')),
    ];

    return UiSheet(
      title: t.t('focus_pick'),
      child: ListView.builder(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: head.length + tasks.length,
        itemBuilder: (context, i) {
          if (i < head.length) return head[i];
          final task = tasks[i - head.length];
          return option(
            icon: Icons.radio_button_unchecked_rounded,
            title: task.text,
            selected:
                now != null && now.mission == null && now.task.id == task.id,
            start: () => focus.startTask(task.id),
          );
        },
      ),
    );
  }
}
