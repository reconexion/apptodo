import 'package:flutter/painting.dart';

/// Colores sugeridos para categorias, ordenados para que las primeras
/// queden bien separadas entre si.
const List<int> kTabColors = [
  0xFFE5484D,
  0xFF2F8FE8,
  0xFF35A35A,
  0xFFF08A24,
  0xFF8E5BD9,
  0xFF14A7A0,
  0xFFE2559C,
  0xFFD9B21C,
  0xFF5B6EE8,
  0xFF8AB62F,
  0xFFB3683A,
  0xFF4FB8E0,
  0xFFC04BC4,
  0xFF7A8794,
  0xFFF2776B,
  0xFF2E7D6B,
];

/// Primer color que no este en [used]. Si se acaban los sugeridos,
/// recorre la rueda de tonos hasta dar con uno libre.
int nextTabColor(Set<int> used) {
  for (final c in kTabColors) {
    if (!used.contains(c)) return c;
  }
  for (var i = 0; ; i++) {
    final c = HSLColor.fromAHSL(
      1,
      (i * 137.508) % 360,
      0.6,
      0.42 + (i % 4) * 0.06,
    ).toColor().toARGB32();
    if (!used.contains(c)) return c;
  }
}
