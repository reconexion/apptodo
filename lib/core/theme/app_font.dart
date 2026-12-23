import 'package:flutter/material.dart';

/// Una letra que se puede elegir para la app o para una categoria.
class AppFont {
  const AppFont(
    this.id,
    this.label,
    this.family, {
    this.scale = 0.78,
    this.weight = FontWeight.w400,
  });

  final String id;
  final String label;
  final String family;

  /// Empareja el tamano visual entre letras muy anchas o muy chicas.
  final double scale;

  /// Grosor para el texto normal.
  final FontWeight weight;

  static const jetbrains = AppFont(
    'jetbrains',
    'JetBrains Mono',
    'JetBrainsMono',
    scale: 0.72,
    weight: FontWeight.w500,
  );
  static const vt323 = AppFont('vt323', 'VT323', 'VT323', scale: 1);
  static const nunito = AppFont(
    'nunito',
    'Nunito',
    'Nunito',
    weight: FontWeight.w700,
  );
  static const archivo = AppFont(
    'archivo',
    'Archivo',
    'Archivo',
    weight: FontWeight.w700,
  );

  /// Letra gotica, la del tema Gotico.
  static const pirata = AppFont(
    'pirata',
    'Pirata One',
    'PirataOne',
    scale: 0.95,
  );

  /// Las de terminal van primero.
  static const all = [
    jetbrains,
    vt323,
    AppFont('sharetech', 'Share Tech', 'ShareTechMono', scale: 0.8),
    AppFont(
      'plex',
      'IBM Plex Mono',
      'IBMPlexMono',
      scale: 0.73,
      weight: FontWeight.w500,
    ),
    AppFont('space', 'Space Mono', 'SpaceMono', scale: 0.71),
    AppFont('courier', 'Courier Prime', 'CourierPrime', scale: 0.78),
    nunito,
    archivo,
    pirata,
    AppFont(
      'firamono',
      'Fira Mono',
      'FiraMono',
      scale: 0.72,
      weight: FontWeight.w500,
    ),
    AppFont('press', 'Press Start 2P', 'PressStart2P', scale: 0.5),
    AppFont('silkscreen', 'Silkscreen', 'Silkscreen', scale: 0.68),
    AppFont('elite', 'Special Elite', 'SpecialElite', scale: 0.77),
    AppFont('audiowide', 'Audiowide', 'Audiowide', scale: 0.72),
    AppFont('patrick', 'Patrick Hand', 'PatrickHand', scale: 0.95),
    AppFont(
      'comic',
      'Comic Neue',
      'ComicNeue',
      scale: 0.85,
      weight: FontWeight.w700,
    ),
    AppFont('medieval', 'MedievalSharp', 'MedievalSharp', scale: 0.82),
    AppFont('creepster', 'Creepster', 'Creepster', scale: 0.8),
  ];

  /// null si [id] esta vacio o ya no existe.
  static AppFont? byId(String? id) {
    for (final f in all) {
      if (f.id == id) return f;
    }
    return null;
  }
}
