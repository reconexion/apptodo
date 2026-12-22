import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/audio/sfx_player.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/options.dart';
import '../../domain/entities/task.dart';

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

/// Modo de tareas rapidas: un grupo fijo de pendientes del que no se sale
/// hasta terminar la meta (60 % si no se cambia). Se guarda, asi que cerrar la app no lo quita.
class QuickMode extends ChangeNotifier {
  QuickMode(this._prefs, this._sfx, this._settings) {
    _light = _prefs.getBool(_lightKey) ?? false;
    final raw = _prefs.getString(_sessionKey);
    if (raw != null) {
      try {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        _ids = {for (final id in json['ids'] as List) (id as num).toInt()};
        _startedAt = DateTime.fromMillisecondsSinceEpoch(json['start'] as int);
      } catch (_) {
        // Sesion ilegible: se abre la app normal.
        _ids = const {};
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
  Set<int> _ids = const {};
  DateTime? _startedAt;
  late bool _light;

  bool get active => _startedAt != null;
  DateTime? get startedAt => _startedAt;

  /// Fondo blanco en vez de negro.
  bool get light => _light;

  void setLight(bool value) {
    if (value == _light) return;
    _light = value;
    _prefs.setBool(_lightKey, value);
    notifyListeners();
  }

  /// Las tareas borradas dejan de contar.
  QuickProgress progressOf(List<Task> tasks) => QuickProgress(
    tasks.where((t) => _ids.contains(t.id)).toList(),
    _settings.pick(Pick.quickGoal),
  );

  /// Las pendientes de [tasks] que entrarian a la sesion.
  List<Task> selectFrom(Iterable<Task> tasks) {
    final max = _settings.pick(Pick.quickMax);
    final pending = tasks.where((t) => !t.done);
    return (max == 0 ? pending : pending.take(max)).toList();
  }

  void start(Iterable<Task> tasks) {
    final ids = {for (final t in selectFrom(tasks)) t.id};
    if (ids.isEmpty) return;
    _ids = ids;
    _startedAt = DateTime.now();
    _sfx.hushed = !_settings.on(Flag.quickSound);
    _prefs.setString(
      _sessionKey,
      jsonEncode({
        'ids': ids.toList(),
        'start': _startedAt!.millisecondsSinceEpoch,
      }),
    );
    notifyListeners();
  }

  /// Vuelve a la normalidad solo si ya se cumplio la meta de [tasks].
  bool leave(List<Task> tasks) {
    if (!progressOf(tasks).canLeave) return false;
    _ids = const {};
    _startedAt = null;
    _sfx.hushed = false;
    _prefs.remove(_sessionKey);
    notifyListeners();
    return true;
  }
}
