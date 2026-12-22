import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/haptics.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/options.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../domain/entities/task.dart';
import '../../domain/services/task_identity.dart';
import '../viewmodels/quick_mode.dart';
import '../viewmodels/tasks_view_model.dart';
import '../widgets/add_task_row.dart';
import '../widgets/category_bar.dart';

Future<void> openQuickSetup(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const QuickSetupPage()));

/// Antes de empezar el modo rapido: se eligen las tareas que se haran.
class QuickSetupPage extends StatefulWidget {
  const QuickSetupPage({super.key});

  @override
  State<QuickSetupPage> createState() => _QuickSetupPageState();
}

class _QuickSetupPageState extends State<QuickSetupPage> {
  /// Filtro de la lista; lo elegido se conserva al cambiarlo.
  late int _tabId;
  final Set<int> _chosen = {};

  @override
  void initState() {
    super.initState();
    final vm = context.read<TasksViewModel>();
    _tabId = vm.countIn(vm.activeTabId).pending > 0
        ? vm.activeTabId
        : kAllTabsId;
  }

  /// 0 si no hay limite.
  int get _max => context.read<AppSettings>().pick(Pick.quickMax);
  bool get _full => _max > 0 && _chosen.length >= _max;

  void _toggle(int id) {
    if (!_chosen.contains(id) && _full) return;
    Haptics.selectionClick();
    setState(() => _chosen.contains(id) ? _chosen.remove(id) : _chosen.add(id));
  }

  void _chooseAll(List<Task> visible) => setState(() {
    for (final task in visible) {
      if (_full) break;
      _chosen.add(task.id);
    }
  });

  /// La tarea nueva (o la que ya existia igual) queda elegida.
  Future<void> _add(String text) async {
    final vm = context.read<TasksViewModel>();
    await vm.add(text, tabIds: {if (_tabId != kAllTabsId) _tabId});
    if (!mounted) return;
    final key = taskKey(text);
    setState(() {
      for (final task in vm.tasks) {
        if (!task.done && taskKey(task.text) == key && !_full) {
          _chosen.add(task.id);
          break;
        }
      }
    });
  }

  void _start(List<Task> tasks) {
    final quick = context.read<QuickMode>();
    Navigator.of(context).pop();
    quick.start(tasks);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final t = context.t;
    final vm = context.watch<TasksViewModel>();
    final settings = context.watch<AppSettings>();

    final pending = vm.tasks.where((t) => !t.done).toList();
    final visible = pending
        .where((t) => _tabId == kAllTabsId || t.tabIds.contains(_tabId))
        .toList();
    final chosen = pending.where((t) => _chosen.contains(t.id)).toList();
    final allChosen =
        visible.isNotEmpty && visible.every((t) => _chosen.contains(t.id));
    final needed = QuickProgress.neededOf(
      chosen.length,
      settings.pick(Pick.quickGoal),
    );

    final summary = chosen.isEmpty
        ? t.t('quick_none')
        : t.t('quick_goal', {'total': chosen.length, 'needed': needed});

    return Scaffold(
      backgroundColor: c.panel,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: t.t('close'),
                            onPressed: () => Navigator.of(context).pop(),
                            icon: Icon(Icons.arrow_back_rounded, color: c.ink),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              t.t('quick_which'),
                              style: uiText(c, 26),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (!settings.locked) ...[
                        AddTaskRow(onSubmit: _add),
                        const SizedBox(height: 16),
                      ],
                      if (vm.hasTabs)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              CategoryChip(
                                name: t.t('all_tab'),
                                active: _tabId == kAllTabsId,
                                onTap: () =>
                                    setState(() => _tabId = kAllTabsId),
                              ),
                              for (final tab in vm.tabs)
                                if (vm.countIn(tab.id).pending > 0) ...[
                                  const SizedBox(width: 8),
                                  CategoryChip(
                                    name: tab.name,
                                    color: tab.color,
                                    font: tab.font,
                                    active: _tabId == tab.id,
                                    onTap: () =>
                                        setState(() => _tabId = tab.id),
                                  ),
                                ],
                            ],
                          ),
                        ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              t.t('quick_chosen', {
                                'count': _max == 0
                                    ? chosen.length
                                    : '${chosen.length}/$_max',
                              }),
                              style: uiText(c, 18, color: c.inkDim),
                            ),
                          ),
                          if (visible.isNotEmpty)
                            TextButton(
                              onPressed: allChosen
                                  ? () => setState(
                                      () => _chosen.removeAll(
                                        visible.map((t) => t.id),
                                      ),
                                    )
                                  : _full
                                  ? null
                                  : () => _chooseAll(visible),
                              child: Text(
                                t.t(allChosen ? 'quick_clear' : 'quick_all'),
                                style: uiText(
                                  c,
                                  18,
                                  color: !allChosen && _full
                                      ? c.inkFaint
                                      : readableOn(c.accent, c.panel),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (visible.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            t.t('quick_empty'),
                            textAlign: TextAlign.center,
                            style: uiText(c, 19, color: c.inkDim),
                          ),
                        ),
                      for (final task in visible)
                        Padding(
                          key: ValueKey(task.id),
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _ChoiceTile(
                            task: task,
                            vm: vm,
                            chosen: _chosen.contains(task.id),
                            enabled: _chosen.contains(task.id) || !_full,
                            onTap: () => _toggle(task.id),
                          ),
                        ),
                    ],
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: c.edge)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          summary,
                          textAlign: TextAlign.center,
                          style: uiText(c, 18, color: c.inkDim),
                        ),
                        const SizedBox(height: 10),
                        Semantics(
                          button: true,
                          enabled: chosen.isNotEmpty,
                          child: IgnorePointer(
                            ignoring: chosen.isEmpty,
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 180),
                              opacity: chosen.isEmpty ? 0.4 : 1,
                              child: UiButton(
                                label: t.t('quick_start'),
                                icon: Icons.bolt_rounded,
                                onTap: () => _start(chosen),
                              ),
                            ),
                          ),
                        ),
                      ],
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

/// Tarea que se puede marcar para la sesion.
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.task,
    required this.vm,
    required this.chosen,
    required this.enabled,
    required this.onTap,
  });

  final Task task;
  final TasksViewModel vm;
  final bool chosen;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final tabs = vm.tabs.where((t) => task.tabIds.contains(t.id)).toList();

    return Semantics(
      checked: chosen,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(c.corner(12)),
            color: c.tileBottom,
            border: Border.all(color: chosen ? c.accent : c.edge, width: 1.5),
          ),
          child: Row(
            children: [
              Icon(
                chosen
                    ? Icons.check_box_rounded
                    : Icons.check_box_outline_blank_rounded,
                color: chosen
                    ? readableOn(c.accent, c.tileBottom)
                    : enabled
                    ? c.inkDim
                    : c.inkFaint,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.text,
                      style: uiText(c, 20, color: enabled ? c.ink : c.inkFaint),
                    ),
                    if (tabs.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      CategoryTags(tabs: tabs),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
