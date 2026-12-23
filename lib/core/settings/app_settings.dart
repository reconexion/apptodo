import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../audio/sfx_player.dart';
import '../haptics.dart';
import 'app_icon.dart';
import 'cat_place.dart';
import 'options.dart';

/// Desde donde se pueden crear tareas.
enum AddMode {
  /// Campo visible en la pantalla principal.
  home,

  /// Solo desde configuracion.
  settings,

  /// No se crean tareas nuevas, ni escribiendo ni importando.
  locked,
}

/// Preferencias que sobreviven al cerrar la app.
class AppSettings extends ChangeNotifier {
  AppSettings(this._prefs, this._sfx, [this._icons = const AppIconService()]) {
    _addMode =
        AddMode.values.asNameMap()[_prefs.getString(_addKey)] ??
        AddMode.settings;
    _place =
        CatPlace.values.asNameMap()[_prefs.getString(_placeKey)] ??
        CatPlace.field;
    _catMoves = _prefs.getBool(_catKey) ?? true;
    _sfx.muted = _prefs.getBool(_muteKey) ?? false;
    _applyOptions();
    _loadIcon();
  }

  static const _addKey = 'todoapp.addMode';
  static const _muteKey = 'todoapp.muted';
  static const _placeKey = 'todoapp.catPlace';
  static const _catKey = 'todoapp.catMoves';
  static const _titleKey = 'todoapp.title';

  final SharedPreferences _prefs;
  final SfxPlayer _sfx;
  final AppIconService _icons;
  AppIcon? _icon;

  /// null si no se puede cambiar en este telefono.
  AppIcon? get icon => _icon;
  late AddMode _addMode;
  late CatPlace _place;
  late bool _catMoves;

  /// Donde esta el gato: un lugar fijo o el de su viaje.
  CatPlace get place {
    final fixed = pick(Pick.catPlace);
    return fixed == 0 ? _place : CatPlace.values[fixed - 1];
  }

  static String _flagKey(Flag f) => 'todoapp.flag.${f.name}';
  static String _pickKey(Pick p) => 'todoapp.pick.${p.name}';

  bool on(Flag flag) => _prefs.getBool(_flagKey(flag)) ?? flag.initial;

  int pick(Pick pick) {
    final saved = _prefs.getInt(_pickKey(pick));
    return pick.choices.contains(saved) ? saved! : pick.initial;
  }

  void setFlag(Flag flag, bool value) {
    _prefs.setBool(_flagKey(flag), value);
    _applyOptions();
    notifyListeners();
  }

  void setPick(Pick pick, int value) {
    _prefs.setInt(_pickKey(pick), value);
    _applyOptions();
    notifyListeners();
  }

  /// Titulo propio del inicio; vacio usa el de la app.
  String get title => _prefs.getString(_titleKey) ?? '';

  void setTitle(String value) {
    final clean = value.trim();
    if (clean == title) return;
    _prefs.setString(_titleKey, clean);
    notifyListeners();
  }

  /// Regresa todos los [Flag] y [Pick] a su valor original.
  void resetOptions() {
    for (final f in Flag.values) {
      _prefs.remove(_flagKey(f));
    }
    for (final p in Pick.values) {
      _prefs.remove(_pickKey(p));
    }
    _prefs.remove(_titleKey);
    _applyOptions();
    notifyListeners();
  }

  void _applyOptions() {
    Haptics.enabled = on(Flag.haptics);
    _sfx.volume = pick(Pick.volume) / 100;
  }

  bool get catMoves => _catMoves;

  AddMode get addMode => _addMode;
  bool get locked => _addMode == AddMode.locked;
  bool get muted => _sfx.muted;

  void setAddMode(AddMode mode) {
    if (mode == _addMode) return;
    _addMode = mode;
    _prefs.setString(_addKey, mode.name);
    notifyListeners();
  }

  Future<void> _loadIcon() async {
    _icon = await _icons.current();
    if (_icon != null) notifyListeners();
  }

  Future<void> setIcon(AppIcon icon) async {
    if (icon == _icon) return;
    await _icons.select(icon);
    _icon = icon;
    notifyListeners();
  }

  /// El gato se va al siguiente lugar.
  void travel() {
    _place = _place.next;
    _prefs.setString(_placeKey, _place.name);
    notifyListeners();
  }

  void setCatMoves(bool value) {
    if (value == _catMoves) return;
    _catMoves = value;
    _prefs.setBool(_catKey, value);
    notifyListeners();
  }

  void setMuted(bool value) {
    if (value == muted) return;
    _sfx.muted = value;
    _prefs.setBool(_muteKey, value);
    notifyListeners();
  }
}
