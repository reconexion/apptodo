import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/options.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../../missions/presentation/viewmodels/missions_view_model.dart';
import '../../../missions/presentation/widgets/focus_bar.dart';
import '../../../missions/presentation/widgets/mission_celebration.dart';
import '../../../missions/presentation/widgets/missions_entry.dart';
import '../../domain/entities/task.dart';
import '../viewmodels/tasks_view_model.dart';
import '../widgets/add_task_row.dart';
import '../widgets/category_bar.dart';
import '../widgets/confirm_delete.dart';
import '../widgets/gothic_backdrop.dart';
import '../widgets/orb_backdrop.dart';
import '../widgets/quick_entry.dart';
import '../widgets/retro/chassis.dart' as retro;
import '../widgets/retro/task_tile.dart' as retro;
import '../widgets/skin_backdrop.dart';
import '../widgets/summary_card.dart';
import '../widgets/task_tabs_sheet.dart';
import '../widgets/top_bar.dart';
import '../widgets/wii/chassis.dart' as wii;
import '../widgets/wii/task_tile.dart' as wii;
import 'settings_page.dart';

/// Texto que explica que paso al agregar una tarea.
String? addOutcomeKey(AddOutcome outcome) => switch (outcome) {
  AddOutcome.added => 'msg_added',
  AddOutcome.updated => 'msg_task_updated',
  AddOutcome.duplicate => 'msg_task_duplicate',
  AddOutcome.ignored => null,
};

/// Pantalla principal. La estructura es la misma en todos los temas; solo
/// cambian el fondo y las piezas.
class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  final TextEditingController _search = TextEditingController();
  bool _searchOpen = false;

  /// Cada vez que se vuelve a la app toca un kaomoji distinto.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onRestart: () => context.read<TasksViewModel>().nextKaomoji(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _search.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    _clearSearch();
    setState(() => _searchOpen = !_searchOpen);
  }

  void _clearSearch() {
    _search.clear();
    context.read<TasksViewModel>().clearSearch();
  }

  Future<void> _add(String text) async {
    final t = context.t;
    final c = context.read<ThemeController>().palette;
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await context.read<TasksViewModel>().add(text);
    // Si se agrego, ya se ve en la lista: solo se avisa cuando no.
    if (outcome == AddOutcome.added || outcome == AddOutcome.ignored) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: c.ink,
          content: Text(
            t.t(addOutcomeKey(outcome)!),
            style: uiText(c, 19, color: c.panel),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final t = context.t;
    final vm = context.watch<TasksViewModel>();
    final settings = context.watch<AppSettings>();
    final addMode = settings.addMode;
    final visible = vm.visibleTasks;
    final blank = !vm.loading && !vm.hasTabs && vm.tasks.isEmpty;

    final decor = settings.on(Flag.decor);
    final skyline = c.gothic && decor;

    final header = <Widget>[
      TopBar(
        searching: _searchOpen,
        onSearch: _toggleSearch,
        onSettings: () => openSettings(context),
      ),
      if (_searchOpen) ...[
        const SizedBox(height: 12),
        UiField(
          controller: _search,
          hint: t.t('search_placeholder'),
          icon: Icons.search_rounded,
          autofocus: true,
          action: TextInputAction.search,
          onChanged: vm.search,
        ),
      ],
      if (skyline) const GothicSkyline(),
      if (settings.on(Flag.summary)) ...[
        if (!skyline) const SizedBox(height: 16),
        SummaryCard(
          pending: vm.pending,
          total: vm.tasks.length,
          missions: context.watch<MissionsViewModel>().active.length,
          categories: vm.tabs.where((t) => vm.countIn(t.id).pending > 0).length,
          kaomoji: vm.kaomoji,
          onKaomoji: vm.nextKaomoji,
          place: settings.place,
          catMoves: settings.catMoves,
          catSpeed: settings.pick(Pick.catSpeed),
          showKaomoji: settings.on(Flag.kaomoji),
          showCat: settings.on(Flag.cat),
          showStats: settings.on(Flag.stats),
        ),
      ],
      if (settings.on(Flag.missions)) ...[
        const SizedBox(height: 12),
        const MissionsEntry(),
      ],
      if (settings.on(Flag.quick)) ...[
        const SizedBox(height: 12),
        const QuickEntry(),
      ],
      if (settings.on(Flag.categories) && vm.hasTabs) ...[
        const SizedBox(height: 24),
        CategoryBar(
          tabs: vm.tabs,
          activeId: vm.activeTabId,
          countOf: vm.countIn,
          max: settings.pick(Pick.categoryMax),
          columns: settings.pick(Pick.categoryColumns),
          nav: settings.pick(Pick.categoryNav),
          onSelect: (id) {
            _search.clear();
            vm.selectTab(id);
          },
        ),
      ],
      if (addMode == AddMode.home && vm.canAddTask) ...[
        const SizedBox(height: 16),
        AddTaskRow(onSubmit: _add),
      ],
      if (vm.searching) ...[
        const SizedBox(height: 16),
        Text(
          t.t('log_of_label', {
            'visible': visible.length,
            'total': vm.tabTasks.length,
          }),
          style: uiText(
            c,
            18,
            color: c.inkDim,
          ).copyWith(backgroundColor: c.busy ? c.panel : null),
        ),
      ],
      const SizedBox(height: 20),
      if (blank)
        _Notice(
          title: t.t('no_tabs_title'),
          subtitle: t.t('no_tabs_subtitle'),
          action: UiButton(
            label: t.t('no_tabs_open_settings'),
            onTap: () => openSettings(context),
          ),
        )
      else if (!vm.loading && visible.isEmpty)
        _Notice(
          title: t.t(vm.searching ? 'empty_search_title' : 'empty_tab_title'),
          subtitle: vm.searching ? t.t('empty_search_subtitle') : vm.kaomoji,
        ),
    ];

    final overlay = c.brightness == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    // Todo va en un solo scroll: asi nada se desborda al abrir el teclado
    // ni en pantallas chicas o con letra grande.
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    // Con el teclado abierto se quita para dejarle lugar a la lista.
    final focusBar =
        settings.on(Flag.focus) &&
        vm.pending > 0 &&
        MediaQuery.viewInsetsOf(context).bottom == 0;
    final list = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: header,
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 24 + safeBottom),
              sliver: SliverList.separated(
                itemCount: visible.length,
                separatorBuilder: (_, _) => SizedBox(
                  height: const [4.0, 10.0, 18.0][settings.pick(Pick.density)],
                ),
                itemBuilder: (context, i) => _tile(context, vm, visible[i]),
              ),
            ),
          ],
        ),
      ),
    );

    final content = SafeArea(
      bottom: false,
      child: Column(
        children: [
          if (focusBar)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 488),
                child: const FocusBar(),
              ),
            ),
          Expanded(child: list),
        ],
      ),
    );

    return MissionCelebrationHost(
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlay.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          body: c.flat || !decor
              ? ColoredBox(color: c.panel, child: content)
              : c.skin != Skin.none
              ? SkinBackdrop(child: content)
              : c.gothic
              ? GothicBackdrop(child: content)
              : c.xbox
              ? OrbBackdrop(child: content)
              : isWii(context)
              ? wii.Chassis(child: content)
              : retro.Chassis(child: content),
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, TasksViewModel vm, Task task) {
    final settings = context.read<AppSettings>();
    final showTabs =
        settings.on(Flag.tags) && (vm.isAllSelected || task.tabIds.length > 1);
    Future<bool> confirm() async =>
        !settings.on(Flag.confirmDelete) ||
        await confirmDelete(context, task.text);
    void toggle() => vm.toggle(task.id);
    void delete() => vm.remove(task.id);
    void editTabs() => showTaskTabsSheet(context, vm, task);

    return isWii(context)
        ? wii.TaskTile(
            key: ValueKey(task.id),
            task: task,
            tabs: vm.tabs,
            showTabChips: showTabs,
            onToggle: toggle,
            onDelete: delete,
            confirmDelete: confirm,
            onLongPress: editTabs,
          )
        : retro.TaskTile(
            key: ValueKey(task.id),
            task: task,
            tabs: vm.tabs,
            showTabChips: showTabs,
            onToggle: toggle,
            onDelete: () async {
              if (await confirm()) delete();
            },
            onLongPress: editTabs,
          );
  }
}

/// Aviso centrado para cuando no hay nada que listar.
class _Notice extends StatelessWidget {
  const _Notice({required this.title, required this.subtitle, this.action});

  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;

    final body = Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: uiText(c, 23, color: c.ink),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: uiText(c, 19, color: c.inkDim),
          ),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
    return c.busy ? UiPanel(child: body) : body;
  }
}
