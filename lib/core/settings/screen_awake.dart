import 'package:flutter/services.dart';

/// Evita que la pantalla se apague sola. Por ahora solo Android.
class ScreenAwake {
  const ScreenAwake._();

  static const _channel = MethodChannel('todoapp/screen');

  static Future<void> set(bool on) async {
    try {
      await _channel.invokeMethod<void>('awake', on);
    } on MissingPluginException {
      // Esta plataforma no lo permite.
    }
  }
}
