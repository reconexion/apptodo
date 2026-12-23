import 'package:flutter/services.dart';

/// Iconos de la app que se pueden elegir. El nombre es el mismo que usan
/// AndroidManifest.xml y MainActivity.
enum AppIcon {
  cat,
  computer,
  amber,
  green,
  blue,
  white,
  nyan,
  anime,
  simple,
  gothic,
  fear,
  panda,
  happy,
  nekodark,
  nekolight,
  nekoflag,
  nekoflagdark;

  String get preview => 'assets/icon/preview/$name.png';
}

/// Cambia el icono en el sistema. Por ahora solo Android.
class AppIconService {
  const AppIconService();

  static const _channel = MethodChannel('todoapp/icon');

  /// null si la plataforma no lo permite.
  Future<AppIcon?> current() async {
    try {
      final name = await _channel.invokeMethod<String>('get');
      return AppIcon.values.asNameMap()[name];
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<void> select(AppIcon icon) =>
      _channel.invokeMethod<void>('set', icon.name);
}
