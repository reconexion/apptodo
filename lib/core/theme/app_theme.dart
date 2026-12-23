import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_font.dart';
import 'app_palette.dart';
import 'theme_controller.dart';

/// Letra activa. ThemeController la actualiza al cambiar de tema o de
/// letra. Si no se eligio ninguna, cada tema usa la suya.
class AppFonts {
  const AppFonts._();

  static UiStyle _style = UiStyle.wii;
  static bool _xbox = false;
  static AppFont? _own;
  static AppFont? _choice = AppFont.jetbrains;

  static void use(AppPalette p, AppFont? choice) {
    _style = p.style;
    _xbox = p.xbox;
    _own = title(p);
    _choice = choice;
  }

  /// Letra del titulo en los estilos con marco propio; null en los demas.
  static AppFont? title(AppPalette p) => p.gothic
      ? AppFont.pirata
      : AppFont.byId(switch (p.skin) {
          Skin.none => null,
          Skin.bevel => 'archivo',
          Skin.cyber => 'audiowide',
          Skin.paper => 'patrick',
        });

  /// Etiquetas compactas: todo menos el retro con su letra original.
  static bool get _plain => _style == UiStyle.wii || _choice != null;

  static AppFont get body =>
      _choice ??
      _own ??
      (_style != UiStyle.wii
          ? AppFont.vt323
          : _xbox
          ? AppFont.archivo
          : AppFont.nunito);

  static String get mono => body.family;

  /// Etiquetas y botones: el retro original usa Archivo.
  static String get display => _plain ? body.family : AppFont.archivo.family;

  /// Tamano ajustado a la letra activa.
  static double ms(double size) => size * body.scale;

  static FontWeight get monoWeight => body.weight;

  static double ds(double size) => _plain && size < 11 ? size + 2 : size;
  static double track(double spacing) => _plain ? spacing * 0.3 : spacing;
}

/// Atajo: `context.palette` en cualquier widget bajo el provider.
extension PaletteContext on BuildContext {
  AppPalette get palette => watch<ThemeController>().palette;
}

class AppTheme {
  const AppTheme._();

  static ThemeData from(AppPalette p) {
    final base = p.brightness == Brightness.dark
        ? const ColorScheme.dark()
        : const ColorScheme.light();

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppFonts.mono,
      brightness: p.brightness,
      scaffoldBackgroundColor: p.panelDark,
      colorScheme: base.copyWith(
        primary: p.accent,
        onPrimary: p.onAccent,
        surface: p.panel,
        onSurface: p.ink,
        error: p.danger,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.accent,
        selectionHandleColor: p.accent,
        selectionColor: p.accentDark,
      ),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
    );
  }
}
