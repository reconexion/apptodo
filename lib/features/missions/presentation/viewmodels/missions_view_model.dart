import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/audio/sfx_player.dart';
import '../../../../core/haptics.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/options.dart';
import '../../../tasks/domain/entities/task.dart';
import '../../../tasks/domain/services/task_identity.dart';
import '../../../tasks/presentation/viewmodels/tasks_view_model.dart';
import '../../domain/entities/mission.dart';
import '../../domain/services/mission_backup_codec.dart';
import '../../domain/usecases/manage_missions.dart';

/// Avance de una mision calculado con las tareas actuales.
class MissionProgress {
  const MissionProgress(this.mission, this.tasks);

  final Mission mission;

  /// Solo las tareas que todavia existen.
  final List<Task> tasks;

  /// Lo que falta por hacer.
  List<Task> get pending => [
    for (final t in tasks)
      if (!t.done) t,
  ];

  int get total => tasks.length;
  int get done => tasks.where((t) => t.done).length;
  double get ratio => total == 0 ? 0 : done / total;
  bool get complete => total > 0 && done == total;
}

typedef ImportSummary = ({int added, int existing, int missions});

/// Escucha las tareas: cuando todas las de una mision quedan marcadas,
/// la da por completada, toca la melodia y avisa para celebrar.
class MissionsViewModel extends ChangeNotifier {
  MissionsViewModel({
    required TasksViewModel tasks,
    required GetMissions getMissions,
    required SaveMission saveMission,
    required DeleteMission deleteMission,
    required UpdateMissions updateMissions,
    required MissionBackupCodec codec,
    required AppSettings settings,
    required SfxPlayer sfx,
  }) : _tasksVm = tasks,
       _getMissions = getMissions,
       _saveMission = saveMission,
       _deleteMission = deleteMission,
       _updateMissions = updateMissions,
       _codec = codec,
       _settings = settings,
       _sfx = sfx {
    _tasksVm.addListener(_onTasksChanged);
  }

  final TasksViewModel _tasksVm;
  final GetMissions _getMissions;
  final SaveMission _saveMission;
  final DeleteMission _deleteMission;
  final UpdateMissions _updateMissions;
  final MissionBackupCodec _codec;
  final AppSettings _settings;
  final SfxPlayer _sfx;

  List<Mission> _missions = const [];
  bool _loaded = false;
  bool get loaded => _loaded;

  /// Tareas hechas por mision en la ultima revision; sirve para saber si
  /// la mision se completo porque se marco una tarea (y no por borrar una).
  final Map<int, Set<int>> _lastDone = {};

  final StreamController<MissionProgress> _celebrations =
      StreamController.broadcast();

  /// Emite cada mision en el momento en que se completa.
  Stream<MissionProgress> get celebrations => _celebrations.stream;

  List<MissionProgress> get missions => [
    for (final m in _missions) _progressOf(m),
  ];

  List<MissionProgress> get active =>
      missions.where((p) => !p.complete).toList();

  int get completedCount => missions.where((p) => p.complete).length;
  bool get hasMissions => _missions.isNotEmpty;

  MissionProgress? byId(int id) {
    for (final m in _missions) {
      if (m.id == id) return _progressOf(m);
    }
    return null;
  }

  MissionProgress _progressOf(Mission m) {
    final byId = {for (final t in _tasksVm.tasks) t.id: t};
    return MissionProgress(m, [
      for (final id in m.taskIds)
        if (byId[id] != null) byId[id]!,
    ]);
  }

  Future<void> load() async {
    // Sin las tareas en memoria, _sync creeria que se borraron todas y
    // vaciaria las misiones.
    await _tasksVm.ready;
    _missions = await _getMissions();
    _loaded = true;
    // Al abrir no se celebra nada: solo se pone al dia.
    await _sync(celebrate: false);
    // La melodia tarda un poco en generarse; se prepara en segundo plano.
    Future.delayed(const Duration(seconds: 1), () => _sfx.preload(Sfx.mission));
  }

  /// Las revisiones van en fila para que dos cambios seguidos no se pisen.
  Future<void> _queue = Future.value();

  Future<void> _enqueue(Future<void> Function() job) {
    final run = _queue.then((_) => job());
    // Un fallo no debe trabar las revisiones siguientes.
    _queue = run.catchError((_) {});
    return run;
  }

  void _onTasksChanged() {
    if (!_loaded || _tasksVm.loading) return;
    _enqueue(() => _sync(celebrate: true));
  }

  /// Revisa todas las misiones contra las tareas actuales.
  Future<void> _sync({required bool celebrate}) async {
    final existing = _tasksVm.tasks.map((t) => t.id).toSet();
    var changed = false;
    final next = <Mission>[];
    final finished = <MissionProgress>[];

    for (final m in _missions) {
      // Quita tareas que ya no existen.
      var mission = m;
      if (!existing.containsAll(m.taskIds)) {
        mission = m.copyWith(taskIds: m.taskIds.intersection(existing));
        changed = true;
      }

      final p = _progressOf(mission);
      final doneNow = p.tasks.where((t) => t.done).map((t) => t.id).toSet();
      final before = _lastDone[mission.id] ?? doneNow;
      final gainedDone = doneNow.difference(before).isNotEmpty;
      _lastDone[mission.id] = doneNow;

      if (p.complete && !mission.completed) {
        mission = mission.copyWith(completed: true);
        changed = true;
        if (celebrate && gainedDone) finished.add(_progressOf(mission));
      } else if (!p.complete && mission.completed) {
        // Se desmarco una tarea: la mision se reabre.
        mission = mission.copyWith(completed: false);
        changed = true;
      }
      next.add(mission);
    }

    if (changed) _missions = await _updateMissions(next);
    notifyListeners();

    for (final p in finished) {
      if (_settings.on(Flag.missionMusic)) _sfx.play(Sfx.mission);
      Haptics.heavyImpact();
      _settings.travel();
      if (_settings.on(Flag.celebrate)) _celebrations.add(p);
    }
  }

  /// Crea o edita. Devuelve false si falta titulo o tareas.
  Future<bool> save({
    int id = 0,
    required String title,
    required String description,
    required Set<int> taskIds,
  }) async {
    if (title.trim().isEmpty || taskIds.isEmpty) return false;
    final previous = id == 0 ? null : byId(id)?.mission;
    _missions = await _saveMission(
      Mission(
        id: id,
        title: title,
        description: description,
        taskIds: taskIds,
        completed: previous?.completed ?? false,
      ),
    );
    // Guardar no celebra: si eliges puras tareas ya hechas, la mision
    // simplemente aparece como completada.
    _lastDone.clear();
    await _sync(celebrate: false);
    _sfx.play(Sfx.add);
    return true;
  }

  Future<void> remove(int id) async {
    _missions = await _deleteMission(id);
    _lastDone.remove(id);
    _sfx.play(Sfx.delete);
    notifyListeners();
  }

  /// Solo las misiones, con sus tareas.
  String exportMissions() =>
      _codec.encode(_missions, _tasksVm.tasks, _tasksVm.tabs);

  /// Respaldo completo: tareas, categorias y misiones.
  Future<String> exportAll() async {
    final tasks = await _tasksVm.buildBackup();
    return _missions.isEmpty ? tasks : '$tasks\n\n${exportMissions()}';
  }

  /// Importa tareas, misiones o ambas. Lanza [FormatException] si el texto
  /// no trae nada de lo pedido.
  Future<ImportSummary> import(String raw, {bool missionsOnly = false}) async {
    final parts = _codec.split(raw);
    if (missionsOnly && parts.missions.isEmpty) {
      throw const FormatException('No hay misiones en el texto.');
    }

    var added = 0;
    var existing = 0;
    if (!missionsOnly) {
      try {
        final r = await _tasksVm.restoreBackup(
          parts.tasks,
          intoTabId: _tasksVm.activeTabId,
        );
        added += r.added;
        existing += r.existing;
      } on FormatException {
        if (parts.missions.isEmpty) rethrow;
      }
    }

    // Las tareas que piden las misiones y todavia no existen.
    final lines = [for (final d in parts.missions) ...d.taskLines];
    if (lines.isNotEmpty) {
      final known = {for (final t in _tasksVm.tasks) taskKey(t.text)};
      final missing = [
        for (final line in lines)
          if (!known.contains(taskKey(_codec.textOf(line)))) line,
      ];
      if (missing.isNotEmpty) {
        final r = await _tasksVm.restoreBackup(
          missing.join('\n'),
          intoTabId: 0,
        );
        added += r.added;
      }
    }

    var missions = 0;
    await _enqueue(() async {
      missions = await _mergeMissions(parts.missions);
    });
    return (added: added, existing: existing, missions: missions);
  }

  /// Una mision con el mismo titulo no se repite: solo suma tareas.
  Future<int> _mergeMissions(List<MissionDraft> drafts) async {
    final idByKey = <String, int>{};
    for (final t in _tasksVm.tasks) {
      idByKey.putIfAbsent(taskKey(t.text), () => t.id);
    }
    final next = [..._missions];
    var nextId = next.fold<int>(0, (m, x) => x.id > m ? x.id : m);
    var touched = 0;

    for (final d in drafts) {
      final ids = {
        for (final line in d.taskLines) ?idByKey[taskKey(_codec.textOf(line))],
      };
      if (ids.isEmpty) continue;
      final key = taskKey(d.title);
      final at = next.indexWhere((m) => taskKey(m.title) == key);
      if (at < 0) {
        next.add(
          Mission(
            id: ++nextId,
            title: d.title,
            description: d.description.join('\n'),
            taskIds: ids,
          ),
        );
        touched++;
      } else if (!next[at].taskIds.containsAll(ids)) {
        next[at] = next[at].copyWith(taskIds: {...next[at].taskIds, ...ids});
        touched++;
      }
    }

    if (touched > 0) {
      _missions = await _updateMissions(next);
      _lastDone.clear();
      await _sync(celebrate: false);
    }
    return touched;
  }

  /// Une tareas repetidas. Primero apunta las misiones a la copia que se
  /// queda, para que no pierdan tareas.
  Future<int> mergeDuplicateTasks() async {
    var count = 0;
    await _enqueue(() async {
      final targets = _tasksVm.duplicates;
      count = targets.length;
      if (count == 0) return;
      _missions = await _updateMissions([
        for (final m in _missions)
          m.copyWith(taskIds: {for (final id in m.taskIds) targets[id] ?? id}),
      ]);
      await _tasksVm.mergeDuplicates();
      _lastDone.clear();
      await _sync(celebrate: false);
    });
    return count;
  }

  @override
  void dispose() {
    _tasksVm.removeListener(_onTasksChanged);
    _celebrations.close();
    super.dispose();
  }
}
