import 'dart:math' as math;

import '../../../../core/settings/cat_place.dart';

/// Cuadricula de letras donde se dibujan el paisaje y el gato.
class AsciiGrid {
  AsciiGrid(this.cols)
    : _chars = List.generate(rows, (_) => List.filled(cols, ' ')),
      _cat = List.generate(rows, (_) => List.filled(cols, false));

  static const rows = 6;

  final int cols;
  final List<List<String>> _chars;
  final List<List<bool>> _cat;

  /// Escribe [text] en (x, y); lo que se sale no se dibuja. Los espacios
  /// de las orillas son transparentes.
  void put(int x, int y, String text, {bool cat = false}) {
    if (y < 0 || y >= rows) return;
    final from = text.length - text.trimLeft().length;
    final to = text.trimRight().length;
    for (var i = from; i < to; i++) {
      final at = x + i;
      if (at < 0 || at >= cols) continue;
      _chars[y][at] = text[i];
      _cat[y][at] = cat;
    }
  }

  void art(int x, int y, List<String> lines, {bool cat = false}) {
    for (final (i, line) in lines.indexed) {
      put(x, y + i, line, cat: cat);
    }
  }

  /// Repite [pattern] a lo ancho, corrido [shift] letras.
  void tile(int y, String pattern, [int shift = 0]) {
    for (var x = 0; x < cols; x++) {
      put(x, y, pattern[(x + shift) % pattern.length]);
    }
  }

  /// Tramos seguidos del mismo tipo, listos para pintar.
  Iterable<(String, bool)> get runs sync* {
    for (var y = 0; y < rows; y++) {
      var start = 0;
      for (var x = 1; x <= cols; x++) {
        if (x < cols && _cat[y][x] == _cat[y][start]) continue;
        yield (_chars[y].sublist(start, x).join(), _cat[y][start]);
        start = x;
      }
      if (y < rows - 1) yield ('\n', false);
    }
  }
}

/// Dibuja un cuadro completo: [t] avanza unas 5 veces por segundo.
AsciiGrid drawScene(
  CatPlace place,
  int cols,
  int t, {
  required bool asleep,
  required bool happy,
}) {
  final g = AsciiGrid(cols);
  _backdrop(place, g, t);
  _cat(place, g, t, asleep: asleep, happy: happy);
  return g;
}

/// El gato corriendo a toda velocidad: el suelo y las lineas pasan rapido
/// y el se queda cerca del centro.
AsciiGrid drawRun(int cols, int t, {required bool happy}) {
  final g = AsciiGrid(cols);
  for (var i = 0; i < 5; i++) {
    final length = 2 + _mix(i) % 4;
    final span = cols + length;
    final x = cols - (t * (2 + i % 2) + _mix(i + 20)) % span;
    g.put(x, i, '-' * length);
  }
  g.tile(5, "_.__,___'__.____,__", t * 2);

  final x = (cols - 8) ~/ 2 + (math.sin(t / 9) * 2).round();
  // Zancada: se estira en el aire y recoge las patas al caer.
  final step = t % 4;
  final y = step < 2 ? 1 : 2;
  final eyes = happy
      ? '^.^'
      : t % 26 < 2
      ? '-.-'
      : 'o.o';
  if (step >= 2) g.put(x - 4, 4, step == 2 ? 'o .' : '. o');
  g.art(x, y, [
    '  /\\_/\\${happy ? ' *' : ''}',
    '${step.isEven ? '~' : '-'}( $eyes )',
    const [' _/   \\_', '  /   \\', '  \\ /', '  | |'][step],
  ], cat: true);
  return g;
}

void _cat(
  CatPlace place,
  AsciiGrid g,
  int t, {
  required bool asleep,
  required bool happy,
}) {
  const width = 8;
  final span = math.max(1, g.cols - width);
  final at = t % (span * 2);
  final right = at < span;
  final x = asleep ? span ~/ 3 : (right ? at : span * 2 - at);

  final y = switch (place) {
    // Flota.
    CatPlace.space => 1 + (math.sin(t / 5) * 1.4).round().clamp(-1, 1),
    // Va en su barquito.
    CatPlace.water => 0,
    // Da saltitos cuando esta contento.
    _ => happy && t.isEven ? 1 : 2,
  };

  if (place == CatPlace.water) g.put(x - 1, 3, r'\________/');

  if (asleep) {
    final z = ['', 'z', 'zZ', 'zZz'][t ~/ 3 % 4];
    g.art(x, y, [' /\\_/\\  $z', '( -.- )', ' (")(")~'], cat: true);
    return;
  }
  final eyes = happy
      ? '^.^'
      : t % 14 == 0
      ? '-.-'
      : 'o.o';
  final pad = right ? ' ' : '';
  g.art(x, y, [
    '$pad /\\_/\\${happy ? ' *' : ''}',
    right ? '~( $eyes )' : '( $eyes )~',
    pad + (t.isEven ? ' d   b' : '  b d'),
  ], cat: true);
}

/// Numero fijo pero revuelto, para repartir estrellas y copos.
int _mix(int n) => (n * 7919 + 104729) % 1009;

void _backdrop(CatPlace place, AsciiGrid g, int t) {
  final w = g.cols;

  /// Algo que cruza la pantalla hacia la izquierda y vuelve a entrar.
  int crossing(int length, int speed, [int offset = 0]) =>
      w - (t ~/ speed + offset) % (w + length);

  switch (place) {
    case CatPlace.field:
      g.put(crossing(6, 5), 0, '.-~~-.');
      g.put(crossing(5, 7, w ~/ 2), 1, '(~~~)');
      g.art(w - 9, 1, [' ,@@@,', '@@@@@@@', " '@@@'", '   ||']);
      g.put(crossing(2, 2), 1 + t ~/ 2 % 2, t.isEven ? '}{' : '||');
      g.tile(5, "_.__,___'__.____,__");

    case CatPlace.space:
      for (var i = 0; i < w ~/ 3; i++) {
        final on = (t ~/ 2 + i) % 7;
        g.put(
          _mix(i) % w,
          _mix(i + 50) % 5,
          on == 0
              ? '*'
              : on == 1
              ? '+'
              : '.',
        );
      }
      g.art(w - 10, 0, ['   ___', '--(___)--']);
      g.put(crossing(5, 1, 20), 3, '*----');
      g.tile(5, '___(_)______.____(__)___');

    case CatPlace.desert:
      g.art(w - 8, 0, [t ~/ 3 % 2 == 0 ? r'\ | /' : r'- | -', '- O -']);
      for (final x in [3, w ~/ 2 + 4]) {
        g.art(x, 2, ['  _', '|_| |', '  |_|']);
      }
      final roll = crossing(3, 1);
      g.put(roll, t % 6 < 2 ? 3 : 4, ['(@)', '(%)', '(#)'][t % 3]);
      g.tile(5, '__..--..____..-.___');

    case CatPlace.water:
      g.art(w - 8, 0, [r'\ | /', '- O -']);
      g.put(w - crossing(3, 3), 0, t.isEven ? r'\v/' : '-v-');
      g.tile(4, '~~^~~~~^^~', t ~/ 2);
      g.tile(5, '  ~     ~  ', t ~/ 3);
      g.put(crossing(4, 2), 5, '<><');
      g.put(w - crossing(4, 3, 9), 5, '><>');

    case CatPlace.antarctic:
      g.art(w - 11, 2, ['  .---.', ' /_|_|_\\', '|__|^|__|']);
      g.art(4, t % 8 < 2 ? 1 : 2, ['  _', ' (")>', '<(_)>']);
      for (var i = 0; i < w ~/ 3; i++) {
        final y = (t ~/ 2 + _mix(i)) % 5;
        g.put((_mix(i + 9) + t ~/ 4) % w, y, i % 4 == 0 ? '*' : '.');
      }
      g.tile(5, '=--====-===--=====-');

    case CatPlace.forest:
      for (var x = 1; x < w; x += 11) {
        g.art(x, x.isEven ? 2 : 1, [
          '  ^',
          ' /^\\',
          '/^^^\\',
          if (x.isOdd) '  |',
        ]);
      }
      g.put(crossing(2, 2), 0, t ~/ 2 % 2 == 0 ? 'vv' : '^^');
      g.tile(5, 'wWw__ww,_wWw__.w');

    case CatPlace.city:
      for (var x = 0, i = 0; x < w; x += 8, i++) {
        final top = 1 + _mix(i) % 3;
        g.put(x, top - 1, ' _____');
        for (var y = top; y < 5; y++) {
          final a = (_mix(i * 5 + y) + t ~/ 9) % 3 == 0 ? '#' : '.';
          final b = (_mix(i * 9 + y) + t ~/ 11) % 3 == 0 ? '#' : '.';
          g.put(x, y, '| $a$b |');
        }
      }
      g.tile(5, '__ __ __ ', t);
  }
}
