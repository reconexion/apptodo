import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/l10n/language_controller.dart';
import '../../../../core/settings/app_icon.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/options.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/widgets/font_picker.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../../missions/presentation/viewmodels/missions_view_model.dart';
import '../../domain/entities/task_tab.dart';
import '../viewmodels/quick_mode.dart';
import '../viewmodels/tasks_view_model.dart';
import '../widgets/add_task_row.dart';
import '../widgets/category_bar.dart';
import '../widgets/category_color_sheet.dart';
import '../widgets/option_tiles.dart';
import 'quick_page.dart';
import '../widgets/hold_button.dart';
import 'tasks_page.dart';

Future<void> openSettings(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage()));

enum _Section {
  tasks,
  categories,
  display,
  theme,
  font,
  icon,
  cat,
  quick,
  backup,
  general,
}

/// Configuracion por secciones: solo una abierta a la vez.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final TextEditingController _importText = TextEditingController();
  final TextEditingController _newTab = TextEditingController();
  late final TextEditingController _title;

  _Section? _open;
  final _keys = {for (final s in _Section.values) s: GlobalKey()};

  /// Categorias para la tarea que se agrega desde aqui.
  late final Set<int> _targets = {if (_vm.canAddTask) _vm.activeTabId};

  String _message = '';
  bool _error = false;

  TasksViewModel get _vm => context.read<TasksViewModel>();

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: context.read<AppSettings>().title);
  }

  @override
  void dispose() {
    _importText.dispose();
    _newTab.dispose();
    _title.dispose();
    super.dispose();
  }

  /// Al abrir una seccion se cierra la otra y todo se mueve: se lleva la
  /// nueva a la parte de arriba para no perderla de vista.
  void _toggle(_Section id) {
    setState(() {
      _open = _open == id ? null : id;
      _message = '';
    });
    if (_open == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _keys[id]!.currentContext;
      if (target == null || !target.mounted) return;
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  /// El resultado aparece dentro de la seccion abierta.
  void _say(String text, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _message = text;
      _error = error;
    });
  }

  Future<void> _addTask(String text) async {
    final t = context.t;
    final outcome = await _vm.add(text, tabIds: {..._targets});
    final key = addOutcomeKey(outcome);
    if (key != null) {
      _say(t.t(key), error: outcome == AddOutcome.duplicate);
    }
  }

  Future<void> _merge() async {
    final t = context.t;
    final n = await context.read<MissionsViewModel>().mergeDuplicateTasks();
    _say(t.t('msg_merged', {'count': n}));
  }

  Future<void> _createTab() async {
    final t = context.t;
    final name = _newTab.text.trim();
    if (name.isEmpty) {
      _say(t.t('msg_tab_name_needed'), error: true);
      return;
    }
    await _vm.createTab(name);
    if (!mounted) return;
    _newTab.clear();
    _say(t.t('msg_tab_created', {'name': name}));
  }

  Future<void> _renameTab(TaskTab tab, String name) async {
    final t = context.t;
    final clean = name.trim();
    if (clean.isEmpty || clean == tab.name) return;
    await _vm.rename(tab.id, clean);
    _say(t.t('msg_tab_renamed', {'name': clean}));
  }

  Future<void> _deleteTab(TaskTab tab) async {
    final t = context.t;
    await _vm.removeTab(tab.id);
    _targets.remove(tab.id);
    _say(t.t('msg_tab_deleted', {'name': tab.name}));
  }

  Future<void> _copy() async {
    final t = context.t;
    final text = await context.read<MissionsViewModel>().exportAll();
    await Clipboard.setData(ClipboardData(text: text));
    _say(t.t('msg_copied'));
  }

  Future<void> _paste() async {
    final t = context.t;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = data?.text ?? '';
    if (text.isEmpty) {
      _say(t.t('msg_clipboard_empty'), error: true);
      return;
    }
    _importText.text = text;
    _say(t.t('msg_pasted'));
  }

  Future<void> _import() async {
    final t = context.t;
    final raw = _importText.text.trim();
    if (raw.isEmpty) {
      _say(t.t('msg_backup_needed'), error: true);
      return;
    }
    final locked = context.read<AppSettings>().locked;
    try {
      final r = await context.read<MissionsViewModel>().import(raw);
      if (!mounted) return;
      _importText.clear();
      _say(
        t.t(locked ? 'msg_import_locked' : 'msg_import_done', {
          'added': r.added,
          'existing': r.existing,
          'missions': r.missions,
        }),
      );
    } on FormatException {
      _say(t.t('msg_import_invalid'), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final t = context.t;
    final vm = context.watch<TasksViewModel>();
    final settings = context.watch<AppSettings>();
    final theme = context.watch<ThemeController>();
    final lang = context.watch<LanguageController>();
    final quick = context.watch<QuickMode>();

    final modeName = t.t('add_mode_${settings.addMode.name}');
    final sections = [
      _section(
        _Section.tasks,
        Icons.checklist_rounded,
        t.t('settings_tasks'),
        modeName,
        () => _tasks(vm, settings),
      ),
      _section(
        _Section.categories,
        Icons.label_outline_rounded,
        t.t('settings_tabs'),
        '${vm.tabs.length}',
        () => _categories(vm),
      ),
      _section(
        _Section.display,
        Icons.dashboard_customize_outlined,
        t.t('settings_display'),
        '',
        () => [
          _label(t.t('settings_home_title')),
          UiField(
            controller: _title,
            hint: t.t('brand'),
            maxLength: 24,
            action: TextInputAction.done,
            onChanged: settings.setTitle,
          ),
          const PickTile(Pick.textSize),
          const FlagTile(Flag.decor),
          if (settings.on(Flag.decor)) const FlagTile(Flag.motion),
          const SizedBox(height: 10),
          _label(t.t('settings_show')),
          for (final f in Flag.home) ...[
            FlagTile(f),
            if (f == Flag.focus && settings.on(f)) ...[
              PickTile(Pick.focusColor, colors: QuickColors.samples),
              const FlagTile(Flag.focusTime),
            ],
          ],
          const PickTile(Pick.categoryNav),
          const PickTile(Pick.categoryMax),
          const PickTile(Pick.categoryColumns),
          const SizedBox(height: 10),
          _label(t.t('settings_list')),
          const PickTile(Pick.sort),
          const PickTile(Pick.density),
          const FlagTile(Flag.tags),
          const FlagTile(Flag.hideDone),
          const FlagTile(Flag.confirmDelete),
          const FlagTile(Flag.openAll),
        ],
      ),
      _section(
        _Section.theme,
        Icons.palette_outlined,
        t.t('settings_theme'),
        theme.palette.label,
        () => [
          UiButton(
            label: t.t('settings_theme_random'),
            icon: Icons.casino_rounded,
            onTap: () {
              final others = theme.available
                  .where((p) => p.id != theme.palette.id)
                  .toList();
              theme.select(others[Random().nextInt(others.length)]);
            },
          ),
          const SizedBox(height: 14),
          _themes(theme),
        ],
      ),
      _section(
        _Section.font,
        Icons.text_fields_rounded,
        t.t('settings_font'),
        theme.font?.label ?? t.t('font_theme'),
        () => [
          FontPicker(
            value: theme.font?.id ?? '',
            defaultLabel: t.t('font_theme'),
            onChanged: theme.selectFont,
          ),
          const SizedBox(height: 12),
          _hint(t.t('settings_font_hint')),
        ],
      ),
      if (settings.icon case final icon?)
        _section(
          _Section.icon,
          Icons.apps_rounded,
          t.t('settings_icon'),
          t.t('icon_${icon.name}'),
          () => [
            _icons(settings, icon),
            const SizedBox(height: 12),
            _hint(t.t('settings_icon_hint')),
          ],
        ),
      _section(
        _Section.cat,
        Icons.pets_rounded,
        t.t('settings_cat'),
        t.t(settings.catMoves ? 'settings_on' : 'settings_off'),
        () => [
          UiChoice<bool>(
            options: {true: t.t('settings_on'), false: t.t('settings_off')},
            value: settings.catMoves,
            onChanged: settings.setCatMoves,
          ),
          const SizedBox(height: 10),
          const PickTile(Pick.catSpeed),
          const PickTile(Pick.catPlace),
          _hint(t.t('settings_cat_hint')),
        ],
      ),
      _section(
        _Section.quick,
        Icons.bolt_rounded,
        t.t('quick_title'),
        '${settings.pick(Pick.quickGoal)}%',
        () => [
          const PickTile(Pick.quickGoal),
          const PickTile(Pick.quickMax),
          const FlagTile(Flag.quickRgb),
          if (!settings.on(Flag.quickRgb))
            PickTile(Pick.quickColor, colors: QuickColors.samples),
          const SizedBox(height: 10),
          _label(t.t('quick_background')),
          UiChoice<bool>(
            options: {false: t.t('quick_black'), true: t.t('quick_white')},
            value: quick.light,
            onChanged: quick.setLight,
          ),
          const SizedBox(height: 10),
          const PickTile(Pick.quickGlow),
          const PickTile(Pick.quickPace),
          const PickTile(Pick.quickClock),
          const FlagTile(Flag.quickCat),
          const PickTile(Pick.quickSpeed),
          const FlagTile(Flag.quickOne),
          const FlagTile(Flag.quickHideDone),
          const FlagTile(Flag.quickSound),
          const FlagTile(Flag.quickAwake),
        ],
      ),
      _section(
        _Section.backup,
        Icons.save_alt_rounded,
        t.t('settings_backup'),
        '',
        _backup,
      ),
      _section(
        _Section.general,
        Icons.tune_rounded,
        t.t('settings_general'),
        lang.locale == AppLocale.es ? 'Español' : 'English',
        () => [
          _label(t.t('settings_sound')),
          UiChoice<bool>(
            options: {false: t.t('settings_on'), true: t.t('settings_off')},
            value: settings.muted,
            onChanged: settings.setMuted,
          ),
          const SizedBox(height: 20),
          const PickTile(Pick.volume),
          const FlagTile(Flag.missionMusic),
          const FlagTile(Flag.celebrate),
          const FlagTile(Flag.haptics),
          const SizedBox(height: 20),
          _label(t.t('settings_language')),
          UiChoice<AppLocale>(
            options: const {AppLocale.es: 'Español', AppLocale.en: 'English'},
            value: lang.locale,
            onChanged: lang.select,
          ),
          const SizedBox(height: 20),
          UiButton(
            secondary: true,
            label: t.t('settings_reset'),
            icon: Icons.restart_alt_rounded,
            onTap: () {
              settings.resetOptions();
              _title.clear();
              _say(t.t('msg_reset'));
            },
          ),
          const SizedBox(height: 10),
          _hint(t.t('settings_reset_hint')),
        ],
      ),
    ];

    return Scaffold(
      backgroundColor: c.panel,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                          t.t('settings_title'),
                          style: uiText(c, 28),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  for (final s in sections) ...[s, const SizedBox(height: 12)],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: uiText(context.palette, 20)),
  );

  Widget _icons(AppSettings settings, AppIcon current) {
    final c = context.palette;
    final t = context.t;
    return LayoutBuilder(
      builder: (context, box) => Wrap(
        spacing: 8,
        runSpacing: 12,
        children: [
          for (final icon in AppIcon.values)
            Semantics(
              button: true,
              selected: icon == current,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => settings.setIcon(icon),
                child: SizedBox(
                  width: (box.maxWidth - 16) / 3,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: icon == current
                                ? c.accent
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: Image.asset(icon.preview, width: 64, height: 64),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t.t('icon_${icon.name}'),
                        textAlign: TextAlign.center,
                        style: uiText(
                          c,
                          17,
                          color: icon == current ? c.ink : c.inkDim,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _hint(String text) => Text(
    text,
    style: uiText(
      context.palette,
      18,
      color: context.palette.inkDim,
    ).copyWith(height: 1.3),
  );

  Widget _section(
    _Section id,
    IconData icon,
    String title,
    String value,
    List<Widget> Function() body,
  ) {
    final c = context.palette;
    final open = _open == id;

    return UiPanel(
      key: _keys[id],
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _toggle(id),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(icon, size: 22, color: c.inkDim),
                    const SizedBox(width: 14),
                    Text(title, style: uiText(c, 22)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        value,
                        textAlign: TextAlign.end,
                        style: uiText(c, 18, color: c.inkDim),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      open ? Icons.expand_less : Icons.expand_more,
                      color: c.inkFaint,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...body(),
                  if (_message.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _message,
                        style: uiText(c, 19, color: _error ? c.danger : c.ink),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _tasks(TasksViewModel vm, AppSettings settings) {
    final t = context.t;
    final repeated = vm.duplicates.length;

    return [
      _label(t.t('settings_add_mode')),
      UiChoice<AddMode>(
        options: {for (final m in AddMode.values) m: t.t('add_mode_${m.name}')},
        value: settings.addMode,
        onChanged: settings.setAddMode,
      ),
      const SizedBox(height: 10),
      _hint(t.t('add_mode_${settings.addMode.name}_hint')),
      if (!settings.locked) ...[
        const SizedBox(height: 24),
        if (vm.hasTabs) ...[
          // Con muchas categorias se desplaza aparte y el campo para
          // escribir no se va lejos.
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 250),
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tab in vm.tabs)
                    CategoryChip(
                      name: tab.name,
                      color: tab.color,
                      font: tab.font,
                      active: _targets.contains(tab.id),
                      onTap: () => setState(() {
                        if (!_targets.remove(tab.id)) _targets.add(tab.id);
                      }),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        AddTaskRow(onSubmit: _addTask),
      ],
      if (repeated > 0) ...[
        const SizedBox(height: 24),
        UiButton(
          secondary: true,
          label: t.t('settings_merge', {'count': repeated}),
          icon: Icons.merge_rounded,
          onTap: _merge,
        ),
      ],
    ];
  }

  List<Widget> _categories(TasksViewModel vm) {
    final t = context.t;

    return [
      _hint(t.t('settings_tabs_hint')),
      const SizedBox(height: 16),
      UiField(
        controller: _newTab,
        hint: t.t('settings_new_tab_placeholder'),
        maxLength: 40,
        action: TextInputAction.done,
        onSubmitted: (_) => _createTab(),
      ),
      const SizedBox(height: 10),
      UiButton(
        label: t.t('settings_tab_create'),
        icon: Icons.add_rounded,
        onTap: _createTab,
      ),
      const SizedBox(height: 20),
      for (final tab in vm.tabs) ...[
        _CategoryRow(
          key: ValueKey('${tab.id}:${tab.name}'),
          tab: tab,
          onRename: (name) => _renameTab(tab, name),
          onDelete: () => _deleteTab(tab),
        ),
        const SizedBox(height: 10),
      ],
    ];
  }

  Widget _themes(ThemeController theme) => LayoutBuilder(
    builder: (context, box) => Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final p in theme.available)
          SizedBox(
            width: (box.maxWidth - 10) / 2,
            child: _ThemeOption(
              palette: p,
              selected: p.id == theme.palette.id,
              onTap: () => theme.select(p),
            ),
          ),
      ],
    ),
  );

  List<Widget> _backup() {
    final t = context.t;

    return [
      _hint(t.t('settings_export_hint')),
      const SizedBox(height: 12),
      UiButton(
        label: t.t('settings_copy'),
        icon: Icons.copy_rounded,
        onTap: _copy,
      ),
      const SizedBox(height: 28),
      _hint(t.t('settings_import_hint')),
      const SizedBox(height: 12),
      UiField(
        controller: _importText,
        hint: '[ ] ...',
        size: 18,
        minLines: 3,
        maxLines: 6,
      ),
      const SizedBox(height: 10),
      UiButton(
        secondary: true,
        label: t.t('settings_paste'),
        icon: Icons.content_paste_rounded,
        onTap: _paste,
      ),
      const SizedBox(height: 10),
      HoldButton(
        label: t.t('settings_hold_import'),
        confirmLabel: t.t('settings_hold_confirm'),
        onComplete: _import,
      ),
    ];
  }
}

/// Color, nombre editable y borrar. El seguro para borrar solo aparece
/// al tocar el bote de basura.
class _CategoryRow extends StatefulWidget {
  const _CategoryRow({
    super.key,
    required this.tab,
    required this.onRename,
    required this.onDelete,
  });

  final TaskTab tab;
  final ValueChanged<String> onRename;
  final VoidCallback onDelete;

  @override
  State<_CategoryRow> createState() => _CategoryRowState();
}

class _CategoryRowState extends State<_CategoryRow> {
  late final TextEditingController _name = TextEditingController(
    text: widget.tab.name,
  );
  bool _deleting = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final t = context.t;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Semantics(
              button: true,
              label: t.t('color_title', {'name': widget.tab.name}),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => showCategoryColorSheet(context, widget.tab),
                child: SizedBox(
                  width: 44,
                  height: 48,
                  child: Center(
                    child: CategoryDot(color: widget.tab.color, size: 28),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: UiField(
                controller: _name,
                hint: widget.tab.name,
                color: readableOn(Color(widget.tab.color), c.field),
                borderColor: Color(widget.tab.color),
                font: AppFont.byId(widget.tab.font),
                maxLength: 40,
                maxLines: 2,
                action: TextInputAction.done,
                onSubmitted: widget.onRename,
                onTapOutside: (_) {
                  FocusManager.instance.primaryFocus?.unfocus();
                  widget.onRename(_name.text);
                },
              ),
            ),
            IconButton(
              tooltip: t.t('settings_hold_delete'),
              onPressed: () => setState(() => _deleting = !_deleting),
              icon: Icon(
                _deleting ? Icons.close : Icons.delete_outline_rounded,
                color: c.inkFaint,
              ),
            ),
          ],
        ),
        if (_deleting)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: HoldButton(
              label: t.t('settings_hold_delete'),
              confirmLabel: t.t('settings_hold_confirm'),
              danger: true,
              onComplete: widget.onDelete,
            ),
          ),
      ],
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final AppPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;

    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: palette.panel,
            border: Border.all(
              color: selected ? c.accent : c.edge,
              width: selected ? 3 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  palette.label,
                  style: uiText(c, 18, color: palette.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
