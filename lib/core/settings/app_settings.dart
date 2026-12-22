import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../audio/sfx_player.dart';
import 'app_icon.dart';
import 'cat_place.dart';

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
    _loadIcon();
  }

  static const _addKey = 'todoapp.addMode';
  static const _muteKey = 'todoapp.muted';
  static const _placeKey = 'todoapp.catPlace';
  static const _catKey = 'todoapp.catMoves';

  final SharedPreferences _prefs;
  final SfxPlayer _sfx;
  final AppIconService _icons;
  AppIcon? _icon;

  /// null si no se puede cambiar en este telefono.
  AppIcon? get icon => _icon;
  late AddMode _addMode;
  late CatPlace _place;
  late bool _catMoves;

  CatPlace get place => _place;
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
