import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_font.dart';
import 'app_palette.dart';
import 'app_theme.dart';

/// Guarda y expone el tema elegido. El tema Wii es el default.
class ThemeController extends ChangeNotifier {
  ThemeController(this._prefs)
    : _palette = AppPalettes.byId(_prefs.getString(_key)) {
    _font = AppFont.byId(_prefs.getString(_fontKey) ?? AppFont.jetbrains.id);
    AppFonts.use(_palette, _font);
  }

  // v2: al estrenar el estilo Wii, todos arrancan en el tema nuevo.
  static const _key = 'todoapp.theme.v2';
  static const _fontKey = 'todoapp.font';

  final SharedPreferences _prefs;
  AppPalette _palette;

  AppFont? _font;

  AppPalette get palette => _palette;

  /// null: la letra propia de cada tema.
  AppFont? get font => _font;

  /// Vacio vuelve a la letra de cada tema.
  void selectFont(String id) {
    _font = AppFont.byId(id);
    AppFonts.use(_palette, _font);
    _prefs.setString(_fontKey, id);
    notifyListeners();
  }

  List<AppPalette> get available => AppPalettes.all;

  void select(AppPalette palette) {
    if (palette.id == _palette.id) return;
    _palette = palette;
    AppFonts.use(palette, _font);
    _prefs.setString(_key, palette.id);
    notifyListeners();
  }
}
