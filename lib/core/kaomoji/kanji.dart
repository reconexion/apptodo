import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../settings/app_settings.dart';
import '../settings/options.dart';

/// Kanji que acompana a cada categoria. Se busca por palabras del nombre;
/// si ninguna coincide, le toca uno fijo segun su id.
const Map<String, List<String>> _byWord = {
  '週': ['semana', 'week'],
  '今': ['hoy', 'today', 'urgente'],
  '電': ['tel', 'cel', 'phone', 'llamad'],
  '学': ['universidad', 'escuela', 'estudi', 'clase', 'tarea', 'school'],
  '仕': ['trabajo', 'oficina', 'work', 'job'],
  '家': ['casa', 'hogar', 'home', 'limpi'],
  '力': ['ejercicio', 'gym', 'entren', 'deporte', 'workout'],
  '買': ['compra', 'super', 'shop', 'buy'],
  '金': ['pago', 'dinero', 'banco', 'money', 'finan'],
  '本': ['libro', 'leer', 'lectura', 'book', 'read'],
  '音': ['music', 'músic', 'cancion', 'canción'],
  '遊': ['juego', 'game', 'jugar'],
  '映': ['peli', 'serie', 'movie', 'video', 'anime'],
  '食': ['comida', 'cocina', 'receta', 'food'],
  '旅': ['viaje', 'travel', 'trip'],
  '心': ['salud', 'medic', 'doctor', 'health'],
  '作': ['proyecto', 'project', 'crear', 'diseñ'],
  '機': ['codigo', 'código', 'program', 'code', 'hack', 'compu'],
  '友': ['amig', 'familia', 'friend', 'family'],
};

const _others = ['星', '月', '火', '水', '木', '土', '花', '風', '山', '空'];

String kanjiFor(String name, int id) {
  final words = name.toLowerCase().split(RegExp(r'[^a-záéíóúüñ0-9]+'));
  for (final e in _byWord.entries) {
    if (e.value.any((key) => words.any((w) => w.startsWith(key)))) {
      return e.key;
    }
  }
  return _others[id % _others.length];
}

/// Kanji decorativo: los lectores de pantalla lo ignoran.
class Kanji extends StatelessWidget {
  const Kanji(this.text, {super.key, required this.size, required this.color});

  final String text;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Text(
      // Oculto desde configuracion: no ocupa ancho.
      context.watch<AppSettings>().on(Flag.kanji) ? text : '',
      // Sin esto Android puede usar las formas chinas.
      locale: const Locale('ja'),
      style: TextStyle(
        fontFamilyFallback: const ['Noto Sans CJK JP'],
        fontSize: size,
        height: 1.1,
        fontWeight: FontWeight.w700,
        color: color,
      ),
    ),
  );
}
