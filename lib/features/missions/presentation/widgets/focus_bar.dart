import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/options.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/gloss.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../../tasks/presentation/pages/quick_page.dart';
import '../../../tasks/domain/entities/task.dart';
import '../../../tasks/domain/entities/task_tab.dart';
import '../../../tasks/presentation/viewmodels/tasks_view_model.dart';
import '../../../tasks/presentation/widgets/category_bar.dart';
import '../viewmodels/focus_mode.dart';
import '../viewmodels/missions_view_model.dart';

/// Fijo hasta arriba. Sin nada elegido es un boton encendido para elegir;
/// ya enfocado, una tarjeta discreta con lo que se esta haciendo.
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
    final color = QuickColors(
      context.watch<AppSettings>().pick(Pick.focusColor),
      light: false,
    ).red;
    final ink = _inkOn(color);

    if (now == null) {
      return Semantics(
        button: true,
        child: Pressable(
          pressedScale: 0.96,
          onTap: () => showFocusSheet(context),
          child: _Neon(
            color: color,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.center_focus_strong_rounded, color: ink),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    t.t('focus_pick'),
                    textAlign: TextAlign.center,
                    style: uiText(c, 22, color: ink),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Ya enfocado no llama la atencion: tarjeta normal que se puede ocultar.
    final label = Text(
      context.watch<AppSettings>().on(Flag.focusTime)
          ? '${t.t('focus_now')} · ${_elapsed(t, now.since)}'
          : t.t('focus_now'),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: uiLabel(c),
    );

    if (focus.hidden) {
      return Semantics(
        button: true,
        label: t.t('focus_show'),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => focus.setHidden(false),
          child: UiPanel(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
            child: Row(
              children: [
                Expanded(child: label),
                Icon(Icons.visibility_rounded, size: 20, color: c.inkDim),
              ],
            ),
          ),
        ),
      );
    }

    final mission = now.mission;
    final canSkip = mission != null && mission.pending.length > 1;

    Widget action(String key, IconData icon, VoidCallback onTap) => IconButton(
      tooltip: t.t(key),
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, size: 20, color: c.inkDim),
    );

    return UiPanel(
      padding: const EdgeInsets.fromLTRB(16, 4, 6, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(child: label),
              if (canSkip)
                action('focus_skip', Icons.skip_next_rounded, focus.skip),
              action(
                'focus_hide',
                Icons.visibility_off_rounded,
                () => focus.setHidden(true),
              ),
              action('focus_stop', Icons.close_rounded, focus.stop),
            ],
          ),
          Row(
            children: [
              Semantics(
                button: true,
                label: t.t('focus_done'),
                child: Pressable(
                  onTap: () => tasks.toggle(now.task.id),
                  child: SizedBox(
                    width: 36,
                    height: 44,
                    child: Icon(
                      Icons.radio_button_unchecked_rounded,
                      size: 28,
                      color: c.inkDim,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => showFocusSheet(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        now.task.text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: uiText(c, 21),
                      ),
                      if (mission != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          '${mission.mission.title} · '
                          '${mission.done}/${mission.total}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: uiText(c, 17, color: c.inkDim),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
        ],
      ),
    );
  }
}

/// Negro o blanco, el que tenga mas contraste sobre [color].
Color _inkOn(Color color) =>
    color.computeLuminance() > 0.18 ? Colors.black : Colors.white;

/// Fondo de un solo color encendido, como luz RGB fija: el halo respira y
/// un brillo lo recorre. Igual en todos los temas, para que resalte.
class _Neon extends StatefulWidget {
  const _Neon({
    required this.color,
    required this.padding,
    required this.child,
  });

  final Color color;
  final EdgeInsets padding;
  final Widget child;

  @override
  State<_Neon> createState() => _NeonState();
}

class _NeonState extends State<_Neon> with SingleTickerProviderStateMixin {
  late final AnimationController _light = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOff(context)) {
      _light.stop();
    } else if (!_light.isAnimating) {
      _light.repeat();
    }
  }

  @override
  void dispose() {
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color;
    // El brillo se aleja del color de la letra para no taparla.
    final away = _inkOn(color) == Colors.black ? Colors.white : Colors.black;
    final shine = Color.lerp(color, away, 0.4)!;
    final radius = BorderRadius.circular(context.palette.corner(22));

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _light,
        builder: (context, child) {
          final v = _light.value;
          final breath = 0.5 + 0.5 * math.sin(v * 2 * math.pi);
          return DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment(-4 + 6 * v, -0.4),
                end: Alignment(-2 + 6 * v, 0.4),
                colors: [color, shine, color],
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.35 + 0.4 * breath),
                  blurRadius: 8 + 10 * breath,
                  spreadRadius: 1.5 * breath,
                ),
              ],
            ),
            child: child,
          );
        },
        child: Padding(padding: widget.padding, child: widget.child),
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

/// Para buscar sin importar mayusculas ni acentos.
String _plain(String text) {
  const from = 'áéíóúü';
  const to = 'aeiouu';
  var out = text.trim().toLowerCase();
  for (var i = 0; i < from.length; i++) {
    out = out.replaceAll(from[i], to[i]);
  }
  return out;
}

class FocusSheet extends StatefulWidget {
  const FocusSheet({super.key});

  @override
  State<FocusSheet> createState() => _FocusSheetState();
}

class _FocusSheetState extends State<FocusSheet> {
  final TextEditingController _search = TextEditingController();
  int _tabId = kAllTabsId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final t = context.t;
    final focus = context.watch<FocusMode>();
    final now = focus.now;
    final vm = context.watch<TasksViewModel>();
    final q = _plain(_search.text);

    List<TaskTab> tabsOf(Task task) =>
        vm.tabs.where((tab) => task.tabIds.contains(tab.id)).toList();
    // Escribir el nombre de una categoria tambien encuentra sus tareas.
    bool matches(Task task) =>
        _plain(task.text).contains(q) ||
        tabsOf(task).any((tab) => _plain(tab.name).contains(q));
    bool inTab(Task task) =>
        _tabId == kAllTabsId || task.tabIds.contains(_tabId);

    final tasks = vm.tasks
        .where((t) => !t.done && inTab(t) && matches(t))
        .toList();
    // Una mision sale por su titulo o por alguna de sus tareas; sin
    // pendientes no tiene nada en que enfocarse.
    final missions = context
        .watch<MissionsViewModel>()
        .active
        .where(
          (p) => p.pending.any(
            (t) =>
                inTab(t) && (_plain(p.mission.title).contains(q) || matches(t)),
          ),
        )
        .toList();

    Widget option({
      required IconData icon,
      required String title,
      String? detail,
      List<TaskTab> tabs = const [],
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: uiText(c, 20)),
                      if (tabs.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        CategoryTags(tabs: tabs),
                      ],
                    ],
                  ),
                ),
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
      if (missions.isEmpty && tasks.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text(
            t.t('empty_search_title'),
            textAlign: TextAlign.center,
            style: uiText(c, 20, color: c.inkDim),
          ),
        ),
    ];
    final tabs = vm.tabs.where((tab) => vm.countIn(tab.id).pending > 0);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: UiSheet(
        title: t.t('focus_pick'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: UiField(
                controller: _search,
                hint: t.t('focus_search'),
                icon: Icons.search_rounded,
                action: TextInputAction.search,
                onChanged: (_) => setState(() {}),
              ),
            ),
            if (tabs.isNotEmpty)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: Row(
                  children: [
                    CategoryChip(
                      name: t.t('all_tab'),
                      active: _tabId == kAllTabsId,
                      onTap: () => setState(() => _tabId = kAllTabsId),
                    ),
                    for (final tab in tabs) ...[
                      const SizedBox(width: 8),
                      CategoryChip(
                        name: tab.name,
                        color: tab.color,
                        font: tab.font,
                        active: _tabId == tab.id,
                        onTap: () => setState(() => _tabId = tab.id),
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 10),
            Flexible(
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
                    tabs: tabsOf(task),
                    selected:
                        now != null &&
                        now.mission == null &&
                        now.task.id == task.id,
                    start: () => focus.startTask(task.id),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
