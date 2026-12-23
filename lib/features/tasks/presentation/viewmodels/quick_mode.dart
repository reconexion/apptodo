import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/audio/sfx_player.dart';
import '../../../../core/haptics.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/options.dart';
import '../../data/models/task_model.dart';
import '../../domain/entities/task.dart';
import '../../domain/services/task_identity.dart';

/// Avance de una sesion rapida.
class QuickProgress {
  const QuickProgress(this.tasks, this.goal);

  final List<Task> tasks;

  /// Porcentaje que hay que terminar para poder salir.
  final int goal;

  static int neededOf(int total, int goal) => (total * goal + 99) ~/ 100;

  int get total => tasks.length;
  int get done => tasks.where((t) => t.done).length;
  int get needed => neededOf(total, goal);
  int get missing => (needed - done).clamp(0, total);
  double get ratio => total == 0 ? 1 : done / total;
  bool get canLeave => missing == 0;
}

/// Modo de tareas rapidas: se escriben antes de empezar y no se sale hasta
/// terminar la meta (60 % si no se cambia). Son aparte de las normales: ni
/// se traen de alla ni aparecen alla, y al salir se descartan. Todo se
/// guarda, asi que cerrar la app no lo quita.
class QuickMode extends ChangeNotifier {
  QuickMode(this._prefs, this._sfx, this._settings) {
    _light = _prefs.getBool(_lightKey) ?? false;
    final raw = _prefs.getString(_sessionKey);
    if (raw != null) {
      try {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        _tasks = [
          for (final t in json['tasks'] as List)
            TaskModel.fromJson(t as Map<String, dynamic>, 0),
        ];
        final start = json['start'] as int?;
        _startedAt = start == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(start);
      } catch (_) {
        // Ilegible, o de cuando usaba tareas normales: se abre la app normal.
        _tasks = const [];
        _startedAt = null;
      }
    }
    _sfx.hushed = active && !_settings.on(Flag.quickSound);
  }

  static const _sessionKey = 'todoapp.quick';
  static const _lightKey = 'todoapp.quickLight';

  final SharedPreferences _prefs;
  final SfxPlayer _sfx;
  final AppSettings _settings;
  List<Task> _tasks = const [];
  DateTime? _startedAt;
  late bool _light;

  /// Las que se preparan, o las de la sesion si ya empezo.
  List<Task> get tasks => _tasks;

  bool get active => _startedAt != null;
  DateTime? get startedAt => _startedAt;

  /// Ya no cabe otra segun [Pick.quickMax].
  bool get full {
    final max = _settings.pick(Pick.quickMax);
    return max > 0 && _tasks.length >= max;
  }

  /// Fondo blanco en vez de negro.
  bool get light => _light;

  void setLight(bool value) {
    if (value == _light) return;
    _light = value;
    _prefs.setBool(_lightKey, value);
    notifyListeners();
  }

  QuickProgress get progress =>
      QuickProgress(_tasks, _settings.pick(Pick.quickGoal));

  /// Solo antes de empezar. Una repetida no se agrega dos veces.
  void add(String text) {
    final clean = text.trim();
    if (active || full || clean.isEmpty) return;
    if (_tasks.any((t) => taskKey(t.text) == taskKey(clean))) return;
    final id = _tasks.fold(0, (m, t) => t.id > m ? t.id : m) + 1;
    _tasks = [..._tasks, Task(id: id, text: clean)];
    _sfx.play(Sfx.add);
    Haptics.selectionClick();
    _save();
  }

  void remove(int id) {
    if (active) return;
    _tasks = _tasks.where((t) => t.id != id).toList();
    Haptics.selectionClick();
    _save();
  }

  void clear() {
    if (active) return;
    _tasks = const [];
    _save();
  }

  void toggle(int id) {
    if (!active) return;
    final wasDone = _tasks.firstWhere((t) => t.id == id).done;
    _tasks = [
      for (final t in _tasks) t.id == id ? t.copyWith(done: !t.done) : t,
    ];
    _sfx.play(wasDone ? Sfx.undone : Sfx.done);
    Haptics.lightImpact();
    _save();
  }

  void start() {
    if (active || _tasks.isEmpty) return;
    _startedAt = DateTime.now();
    _sfx.hushed = !_settings.on(Flag.quickSound);
    _save();
  }

  /// Vuelve a la normalidad solo si ya se cumplio la meta.
  bool leave() {
    if (!active || !progress.canLeave) return false;
    _tasks = const [];
    _startedAt = null;
    _sfx.hushed = false;
    _save();
    return true;
  }

  void _save() {
    if (_tasks.isEmpty) {
      _prefs.remove(_sessionKey);
    } else {
      _prefs.setString(
        _sessionKey,
        jsonEncode({
          'tasks': [for (final t in _tasks) TaskModel.fromEntity(t).toJson()],
          'start': _startedAt?.millisecondsSinceEpoch,
        }),
      );
    }
    notifyListeners();
  }
}
