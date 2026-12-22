import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/audio/sfx_player.dart';
import '../../../../core/haptics.dart';
import '../../../../core/kaomoji/kaomoji_set.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/options.dart';
import '../../domain/entities/task.dart';
import '../../domain/entities/task_snapshot.dart';
import '../../domain/entities/task_tab.dart';
import '../../domain/services/task_identity.dart';
import '../../domain/usecases/add_task.dart';
import '../../domain/usecases/delete_task.dart';
import '../../domain/usecases/export_tasks.dart';
import '../../domain/usecases/get_snapshot.dart';
import '../../domain/usecases/import_tasks.dart';
import '../../domain/usecases/manage_tabs.dart';
import '../../domain/usecases/merge_duplicates.dart';
import '../../domain/usecases/set_task_tabs.dart';
import '../../domain/usecases/toggle_task.dart';

/// Filtro especial: junta las tareas de todas las pestanas en una vista.
const int kAllTabsId = -1;

/// Que paso al intentar agregar una tarea.
enum AddOutcome {
  added,

  /// Ya existia: se le sumo la categoria o se volvio a dejar pendiente.
  updated,

  /// Ya existia igual, no cambio nada.
  duplicate,

  /// Texto vacio o modo sin tareas nuevas.
  ignored,
}

class TasksViewModel extends ChangeNotifier {
  TasksViewModel({
    required GetSnapshot getSnapshot,
    required AddTask addTask,
    required ToggleTask toggleTask,
    required DeleteTask deleteTask,
    required SetTaskTabs setTaskTabs,
    required AddTab addTab,
    required RenameTab renameTab,
    required DeleteTab deleteTab,
    required SetTabColor setTabColor,
    required SetTabFont setTabFont,
    required MergeDuplicates mergeDuplicates,
    required AppSettings settings,
    required ExportTasks exportTasks,
    required ImportTasks importTasks,
    required SfxPlayer sfx,
  }) : _getSnapshot = getSnapshot,
       _addTask = addTask,
       _toggleTask = toggleTask,
       _deleteTask = deleteTask,
       _setTaskTabs = setTaskTabs,
       _addTab = addTab,
       _renameTab = renameTab,
       _deleteTab = deleteTab,
       _setTabColor = setTabColor,
       _setTabFont = setTabFont,
       _mergeDuplicates = mergeDuplicates,
       _settings = settings,
       _exportTasks = exportTasks,
       _importTasks = importTasks,
       _sfx = sfx;

  final GetSnapshot _getSnapshot;
  final AddTask _addTask;
  final ToggleTask _toggleTask;
  final DeleteTask _deleteTask;
  final SetTaskTabs _setTaskTabs;
  final AddTab _addTab;
  final RenameTab _renameTab;
  final DeleteTab _deleteTab;
  final SetTabColor _setTabColor;
  final SetTabFont _setTabFont;
  final MergeDuplicates _mergeDuplicates;
  final AppSettings _settings;
  final ExportTasks _exportTasks;
  final ImportTasks _importTasks;
  final SfxPlayer _sfx;

  List<TaskTab> _tabs = const [];
  List<Task> _tasks = const [];

  /// kAllTabsId o un id real (0 solo antes de cargar).
  int _activeTabId = 0;
  bool _loading = true;
  final Completer<void> _ready = Completer();
  String _query = '';

  /// Cambia cada vez que se abre o se vuelve a la app, y al tocarlo.
  String _kaomoji = KaomojiSet.random();
  String get kaomoji => _kaomoji;

  void nextKaomoji() {
    final previous = _kaomoji;
    while (_kaomoji == previous) {
      _kaomoji = KaomojiSet.random();
    }
    notifyListeners();
  }

  List<TaskTab> get tabs => _tabs;
  int get activeTabId => _activeTabId;
  bool get hasTabs => _tabs.isNotEmpty;
  bool get isAllSelected => _activeTabId == kAllTabsId;

  TaskTab? get activeTab {
    if (isAllSelected) return null;
    for (final tab in _tabs) {
      if (tab.id == _activeTabId) return tab;
    }
    return null;
  }

  /// Todas las tareas de todas las pestanas.
  List<Task> get tasks => _tasks;

  /// Las de la pestana activa, o todas si esta seleccionado "TODAS".
  List<Task> get tabTasks {
    if (isAllSelected) return _tasks;
    return _tasks.where((t) => t.tabIds.contains(_activeTabId)).toList();
  }

  /// Las de arriba, filtradas ademas por busqueda.
  List<Task> get visibleTasks {
    final own = _sorted(tabTasks);
    if (_query.isEmpty) {
      return _settings.on(Flag.hideDone)
          ? own.where((t) => !t.done).toList()
          : own;
    }
    final q = _query.toLowerCase();
    return own.where((t) => t.text.toLowerCase().contains(q)).toList();
  }

  List<Task> _sorted(List<Task> own) => switch (_settings.pick(Pick.sort)) {
    1 => [...own.where((t) => !t.done), ...own.where((t) => t.done)],
    2 => [
      ...own,
    ]..sort((a, b) => a.text.toLowerCase().compareTo(b.text.toLowerCase())),
    3 => [...own]..sort((a, b) => b.id.compareTo(a.id)),
    _ => own,
  };

  bool get loading => _loading;

  /// Se cumple cuando las tareas guardadas ya estan en memoria.
  Future<void> get ready => _ready.future;
  String get query => _query;
  bool get searching => _query.isNotEmpty;

  /// Puedes escribir tareas si hay una pestana real seleccionada
  /// (no aplica en "TODAS", porque no sabria a donde mandarlas).
  bool get canAddTask => !isAllSelected && activeTab != null;

  // --- Contadores globales: no cambian al moverte de pestana. ---
  int get pending => _tasks.where((t) => !t.done).length;

  /// Pendientes y total de una categoria, o de todas con [kAllTabsId].
  ({int pending, int total}) countIn(int tabId) {
    final own = tabId == kAllTabsId
        ? _tasks
        : _tasks.where((t) => t.tabIds.contains(tabId));
    return (pending: own.where((t) => !t.done).length, total: own.length);
  }

  void _apply(TaskSnapshot snapshot) {
    _tabs = snapshot.tabs;
    _tasks = snapshot.tasks;

    if (_tabs.isEmpty) {
      _activeTabId = kAllTabsId;
    } else if (_activeTabId != kAllTabsId &&
        _tabs.every((t) => t.id != _activeTabId)) {
      _activeTabId = _tabs.first.id;
    }
    notifyListeners();
  }

  Future<void> load() async {
    if (_settings.on(Flag.openAll)) _activeTabId = kAllTabsId;
    _apply(await _getSnapshot());
    _loading = false;
    if (!_ready.isCompleted) _ready.complete();
    notifyListeners();
  }

  /// Agrega a [tabIds], o a la categoria activa si no se indica.
  Future<AddOutcome> add(String text, {Set<int>? tabIds}) async {
    if (text.trim().isEmpty || _settings.locked) return AddOutcome.ignored;
    final targets = tabIds ?? {if (canAddTask) _activeTabId};

    final key = taskKey(text);
    final same = _tasks.where((t) => taskKey(t.text) == key);
    if (same.isNotEmpty &&
        !same.first.done &&
        same.first.tabIds.containsAll(targets)) {
      return AddOutcome.duplicate;
    }

    final existed = same.isNotEmpty;
    _apply(await _addTask(text, targets));
    _sfx.play(Sfx.add);
    Haptics.selectionClick();
    return existed ? AddOutcome.updated : AddOutcome.added;
  }

  /// Tareas repetidas: id sobrante -> id que se conserva.
  Map<int, int> get duplicates => duplicateTargets(_tasks);

  Future<void> mergeDuplicates() async {
    _apply(await _mergeDuplicates());
    _sfx.play(Sfx.done);
  }

  Future<void> setTabFont(int id, String font) async =>
      _apply(await _setTabFont(id, font));

  Future<void> recolor(int id, int color) async =>
      _apply(await _setTabColor(id, color));

  Future<void> toggle(int id) async {
    final wasDone = _tasks.firstWhere((t) => t.id == id).done;
    _apply(await _toggleTask(id));
    _sfx.play(wasDone ? Sfx.undone : Sfx.done);
    Haptics.lightImpact();
  }

  Future<void> remove(int id) async {
    // Se quita de inmediato: al deslizar para borrar, la tarjeta debe
    // salir del arbol en este mismo frame (lo exige Dismissible).
    _tasks = _tasks.where((t) => t.id != id).toList();
    notifyListeners();
    _apply(await _deleteTask(id));
    _sfx.play(Sfx.delete);
    Haptics.mediumImpact();
  }

  /// Reemplaza el conjunto de pestanas ligadas a una tarea ya creada.
  Future<void> setTaskTabs(int taskId, Set<int> tabIds) async {
    _apply(await _setTaskTabs(taskId, tabIds));
    _sfx.play(Sfx.done);
    Haptics.selectionClick();
  }

  void selectTab(int id) {
    if (_activeTabId == id) return;
    _activeTabId = id;
    _query = '';
    Haptics.selectionClick();
    notifyListeners();
  }

  void selectAll() => selectTab(kAllTabsId);

  Future<void> createTab(String name) async {
    final before = _tabs.map((t) => t.id).toSet();
    final wasEmpty = _tabs.isEmpty;
    _apply(await _addTab(name));

    if (wasEmpty) {
      for (final tab in _tabs) {
        if (!before.contains(tab.id)) {
          _activeTabId = tab.id;
          break;
        }
      }
    }
    _sfx.play(Sfx.add);
    notifyListeners();
  }

  Future<void> rename(int id, String name) async {
    _apply(await _renameTab(id, name));
    _sfx.play(Sfx.done);
  }

  Future<void> removeTab(int id) async {
    _apply(await _deleteTab(id));
    _sfx.play(Sfx.delete);
    Haptics.mediumImpact();
  }

  void search(String value) {
    if (_query == value) return;
    _query = value;
    notifyListeners();
  }

  void clearSearch() {
    if (_query.isEmpty) return;
    _query = '';
    notifyListeners();
  }

  Future<String> buildBackup() => _exportTasks();

  /// Agrega las tareas de un respaldo sin repetir las que ya existen.
  /// Las que no traigan categoria van a [intoTabId].
  Future<({int added, int existing})> restoreBackup(
    String raw, {
    required int intoTabId,
  }) async {
    if (_settings.locked) return (added: 0, existing: 0);
    final before = _tasks.length;
    final result = await _importTasks(raw, intoTabId: intoTabId);
    _apply(result.snapshot);
    _query = '';
    _sfx.play(Sfx.add);
    Haptics.mediumImpact();
    notifyListeners();
    final added = _tasks.length - before;
    return (added: added, existing: result.read - added);
  }
}
