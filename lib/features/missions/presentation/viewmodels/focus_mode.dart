import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/haptics.dart';
import '../../../tasks/domain/entities/task.dart';
import '../../../tasks/presentation/viewmodels/tasks_view_model.dart';
import 'missions_view_model.dart';

/// Lo que se esta haciendo: una tarea suelta o la que toca de una mision.
typedef FocusNow = ({Task task, MissionProgress? mission, DateTime since});

/// Recuerda en que se esta enfocando. En una mision avanza sola a la
/// siguiente tarea pendiente; termina al completarse o borrarse.
class FocusMode extends ChangeNotifier {
  FocusMode(this._prefs, this._tasks, this._missions) {
    _hidden = _prefs.getBool(_hiddenKey) ?? false;
    final raw = _prefs.getString(_key);
    if (raw != null) {
      try {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        _missionId = json['mission'] as int?;
        _taskId = json['task'] as int?;
        _since = DateTime.fromMillisecondsSinceEpoch(json['since'] as int);
      } catch (_) {
        // Ilegible: se empieza sin enfoque.
        _missionId = null;
        _taskId = null;
      }
    }
    _tasks.addListener(_check);
    _missions.addListener(_check);
  }

  static const _key = 'todoapp.focus';
  static const _hiddenKey = 'todoapp.focusHidden';

  final SharedPreferences _prefs;
  final TasksViewModel _tasks;
  final MissionsViewModel _missions;

  int? _missionId;
  int? _taskId;
  DateTime? _since;

  int? get missionId => _missionId;

  late bool _hidden;

  /// Encogido a un renglon que no dice en que se esta trabajando.
  bool get hidden => _hidden;

  void setHidden(bool value) {
    if (value == _hidden) return;
    _hidden = value;
    _prefs.setBool(_hiddenKey, value);
    Haptics.selectionClick();
    notifyListeners();
  }

  FocusNow? get now {
    final since = _since;
    if (since == null) return null;
    final id = _missionId;
    if (id == null) {
      final task = _tasks.tasks
          .where((t) => t.id == _taskId && !t.done)
          .firstOrNull;
      return task == null ? null : (task: task, mission: null, since: since);
    }
    final mission = _missions.byId(id);
    final pending = mission?.pending ?? const <Task>[];
    if (pending.isEmpty) return null;
    return (
      task: pending.firstWhere(
        (t) => t.id == _taskId,
        orElse: () => pending.first,
      ),
      mission: mission,
      since: since,
    );
  }

  void startTask(int id) => _set(null, id, DateTime.now());

  void startMission(int id) => _set(id, null, DateTime.now());

  /// Pasa a otra pendiente de la misma mision, sin marcar la actual.
  void skip() {
    final current = now;
    final pending = current?.mission?.pending;
    if (current == null || pending == null) return;
    final at = pending.indexWhere((t) => t.id == current.task.id);
    _set(_missionId, pending[(at + 1) % pending.length].id, current.since);
  }

  void stop() => _set(null, null, null);

  void _set(int? mission, int? task, DateTime? since) {
    _missionId = mission;
    _taskId = task;
    _since = since;
    if (since == null) {
      _prefs.remove(_key);
    } else {
      _prefs.setString(
        _key,
        jsonEncode({
          'mission': mission,
          'task': task,
          'since': since.millisecondsSinceEpoch,
        }),
      );
    }
    Haptics.selectionClick();
    notifyListeners();
  }

  /// Se suelta en cuanto termina: los ids de lo borrado se pueden reusar.
  void _check() {
    if (_since == null || _tasks.loading || !_missions.loaded) return;
    if (now == null) stop();
  }

  @override
  void dispose() {
    _tasks.removeListener(_check);
    _missions.removeListener(_check);
    super.dispose();
  }
}
