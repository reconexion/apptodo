import '../../domain/entities/task.dart';
import '../../domain/entities/task_snapshot.dart';
import '../../domain/entities/task_tab.dart';
import '../../domain/repositories/task_repository.dart';
import '../../domain/services/tab_colors.dart';
import '../../domain/services/task_identity.dart';
import '../datasources/task_local_data_source.dart';
import '../models/task_model.dart';
import '../models/task_tab_model.dart';

class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl(this._local);

  final TaskLocalDataSource _local;

  List<TaskTabModel>? _tabsCache;
  List<TaskModel>? _tasksCache;

  Future<void> _ensureLoaded() async {
    if (_tabsCache != null && _tasksCache != null) return;

    final tabs = _withColors(await _local.readTabs());
    // fallbackTabId solo importa para respaldos viejos sin tabId; si no
    // hay pestanas todavia, 0 es un valor seguro (no matchea nada real).
    final fallback = tabs.isEmpty ? 0 : tabs.first.id;
    final tasks = await _local.readTasks(fallback);

    _tabsCache = tabs;
    _tasksCache = tasks;
  }

  /// Da un color libre a las categorias que todavia no tienen.
  List<TaskTabModel> _withColors(List<TaskTabModel> tabs) {
    final used = {for (final t in tabs) t.color};
    return [
      for (final t in tabs)
        if (t.color != 0)
          t
        else
          () {
            final color = nextTabColor(used);
            used.add(color);
            return t.copyWith(color: color);
          }(),
    ];
  }

  Future<TaskSnapshot> _commit(
    List<TaskTabModel> rawTabs,
    List<TaskModel> tasks,
  ) async {
    final tabs = _withColors(rawTabs);
    _tabsCache = tabs;
    _tasksCache = tasks;
    await _local.write(tabs, tasks);
    return TaskSnapshot(
      tabs: List<TaskTab>.unmodifiable(tabs),
      tasks: List<Task>.unmodifiable(tasks),
    );
  }

  TaskSnapshot get _snapshot => TaskSnapshot(
    tabs: List<TaskTab>.unmodifiable(_tabsCache!),
    tasks: List<Task>.unmodifiable(_tasksCache!),
  );

  int _nextId(Iterable<int> ids) =>
      ids.fold<int>(0, (max, id) => id > max ? id : max) + 1;

  @override
  Future<TaskSnapshot> load() async {
    await _ensureLoaded();
    return _snapshot;
  }

  @override
  Future<TaskSnapshot> addTask(String text, Set<int> tabIds) async {
    await _ensureLoaded();
    final valid = tabIds.intersection(_tabsCache!.map((t) => t.id).toSet());
    final tasks = _tasksCache!;
    final key = taskKey(text);
    final at = tasks.indexWhere((t) => taskKey(t.text) == key);

    if (at >= 0) {
      final t = tasks[at];
      return _commit(_tabsCache!, [
        ...tasks.take(at),
        TaskModel(id: t.id, text: t.text, tabIds: {...t.tabIds, ...valid}),
        ...tasks.skip(at + 1),
      ]);
    }

    final id = _nextId(tasks.map((t) => t.id));
    return _commit(_tabsCache!, [
      TaskModel(id: id, text: text, tabIds: valid),
      ...tasks,
    ]);
  }

  @override
  Future<TaskSnapshot> mergeDuplicates() async {
    await _ensureLoaded();
    final targets = duplicateTargets(_tasksCache!);
    if (targets.isEmpty) return _snapshot;

    final merged = <int, TaskModel>{};
    for (final t in _tasksCache!) {
      final id = targets[t.id] ?? t.id;
      final prev = merged[id];
      merged[id] = prev == null
          ? t
          : TaskModel(
              id: id,
              text: prev.text,
              tabIds: {...prev.tabIds, ...t.tabIds},
              // Con una copia pendiente, la tarea sigue pendiente.
              done: prev.done && t.done,
            );
    }
    return _commit(_tabsCache!, merged.values.toList());
  }

  @override
  Future<TaskSnapshot> toggleTask(int id) async {
    await _ensureLoaded();
    return _commit(_tabsCache!, [
      for (final t in _tasksCache!)
        if (t.id == id)
          TaskModel(id: t.id, text: t.text, tabIds: t.tabIds, done: !t.done)
        else
          t,
    ]);
  }

  @override
  Future<TaskSnapshot> deleteTask(int id) async {
    await _ensureLoaded();
    return _commit(_tabsCache!, _tasksCache!.where((t) => t.id != id).toList());
  }

  @override
  Future<TaskSnapshot> setTaskTabs(int taskId, Set<int> tabIds) async {
    await _ensureLoaded();
    final validIds = _tabsCache!.map((t) => t.id).toSet();
    return _commit(_tabsCache!, [
      for (final t in _tasksCache!)
        if (t.id == taskId)
          TaskModel(
            id: t.id,
            text: t.text,
            tabIds: tabIds.intersection(validIds),
            done: t.done,
          )
        else
          t,
    ]);
  }

  @override
  Future<TaskSnapshot> addTab(String name) async {
    await _ensureLoaded();
    final id = _nextId(_tabsCache!.map((t) => t.id));
    return _commit([
      ..._tabsCache!,
      TaskTabModel(id: id, name: name),
    ], _tasksCache!);
  }

  @override
  Future<TaskSnapshot> renameTab(int id, String name) async {
    await _ensureLoaded();
    return _commit([
      for (final tab in _tabsCache!)
        if (tab.id == id) tab.copyWith(name: name) else tab,
    ], _tasksCache!);
  }

  @override
  Future<TaskSnapshot> setTabFont(int id, String font) async {
    await _ensureLoaded();
    return _commit([
      for (final tab in _tabsCache!)
        if (tab.id == id) tab.copyWith(font: font) else tab,
    ], _tasksCache!);
  }

  @override
  Future<TaskSnapshot> setTabColor(int id, int color) async {
    await _ensureLoaded();
    return _commit([
      for (final tab in _tabsCache!)
        if (tab.id == id) tab.copyWith(color: color) else tab,
    ], _tasksCache!);
  }

  @override
  Future<TaskSnapshot> deleteTab(int id) async {
    await _ensureLoaded();
    // Ya no se borran las tareas: solo se desligan de la pestana borrada.
    // Pueden quedar sin ninguna pestana, es un estado valido.
    return _commit(_tabsCache!.where((tab) => tab.id != id).toList(), [
      for (final t in _tasksCache!)
        TaskModel(
          id: t.id,
          text: t.text,
          tabIds: t.tabIds.difference({id}),
          done: t.done,
        ),
    ]);
  }

  @override
  Future<TaskSnapshot> replaceAll(List<TaskTab> tabs, List<Task> tasks) async {
    final safeTabs = tabs.map(TaskTabModel.fromEntity).toList();
    var id = 0;
    final safeTasks = [
      for (final t in tasks)
        TaskModel(id: ++id, text: t.text, tabIds: t.tabIds, done: t.done),
    ];
    return _commit(safeTabs, safeTasks);
  }

  @override
  Future<TaskSnapshot> mergeBackup({
    required List<TaskTab> incomingTabs,
    required List<Task> incomingTasks,
    required int intoTabId,
  }) async {
    await _ensureLoaded();

    final tabs = [..._tabsCache!];
    final tasks = [..._tasksCache!];
    var nextTabId = _nextId(tabs.map((t) => t.id));
    var nextTaskId = _nextId(tasks.map((t) => t.id));

    // Posicion de cada texto ya guardado, para no repetirlo.
    final indexByKey = <String, int>{};
    for (var i = 0; i < tasks.length; i++) {
      indexByKey.putIfAbsent(taskKey(tasks[i].text), () => i);
    }

    void merge(Task t, Set<int> tabIds) {
      final key = taskKey(t.text);
      final at = indexByKey[key];
      if (at == null) {
        indexByKey[key] = tasks.length;
        tasks.add(
          TaskModel(
            id: nextTaskId++,
            text: t.text,
            tabIds: tabIds,
            done: t.done,
          ),
        );
        return;
      }
      final old = tasks[at];
      tasks[at] = TaskModel(
        id: old.id,
        text: old.text,
        tabIds: {...old.tabIds, ...tabIds},
        done: old.done,
      );
    }

    if (incomingTabs.isEmpty) {
      // Texto plano sin "## nombre": todo entra a la categoria activa.
      final target = {if (tabs.any((t) => t.id == intoTabId)) intoTabId};
      for (final t in incomingTasks) {
        merge(t, target);
      }
      return _commit(tabs, tasks);
    }

    final resolvedTabId = <int, int>{};
    final usedColors = {for (final t in tabs) t.color};

    for (final incoming in incomingTabs) {
      final match = tabs.where(
        (t) => t.name.toLowerCase() == incoming.name.toLowerCase(),
      );
      if (match.isNotEmpty) {
        resolvedTabId[incoming.id] = match.first.id;
      } else {
        final newId = nextTabId++;
        // El color del respaldo se respeta si nadie mas lo usa.
        final color = usedColors.add(incoming.color) ? incoming.color : 0;
        tabs.add(
          TaskTabModel(
            id: newId,
            name: incoming.name,
            color: color,
            font: incoming.font,
          ),
        );
        resolvedTabId[incoming.id] = newId;
      }
    }

    for (final t in incomingTasks) {
      merge(
        t,
        t.tabIds.map((id) => resolvedTabId[id]).whereType<int>().toSet(),
      );
    }

    return _commit(tabs, tasks);
  }
}
