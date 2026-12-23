import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/kaomoji/kanji.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/options.dart';
import '../../../../core/settings/screen_awake.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../domain/entities/task.dart';
import '../viewmodels/quick_mode.dart';
import '../widgets/ascii_cat.dart';
import '../widgets/category_bar.dart';

/// Un solo color sobre negro o blanco, sin importar el tema de la app.
class QuickColors {
  const QuickColors._(this.back, this.red, this.ink, this.dim, this.onRed);

  /// [index] es el valor de [Pick.quickColor].
  factory QuickColors(int index, {required bool light}) =>
      QuickColors.hue(_hues[index], light: light);

  /// Cualquier tono de 0 a 360 (modo RGB).
  factory QuickColors.hue(double hue, {required bool light}) {
    Color at(double s, double l) => HSLColor.fromAHSL(1, hue, s, l).toColor();
    return light
        ? QuickColors._(
            Colors.white,
            readableOn(at(0.81, 0.45), Colors.white),
            at(0.84, 0.12),
            readableOn(at(0.32, 0.45), Colors.white),
            Colors.white,
          )
        : QuickColors._(
            Colors.black,
            readableOn(at(1, 0.62), Colors.black),
            at(1, 0.95),
            at(0.4, 0.63),
            at(1, 0.06),
          );
  }

  static const _hues = [0.0, 28.0, 215.0, 130.0, 270.0, 325.0];

  static List<Color> get samples => [
    for (var i = 0; i < _hues.length; i++) QuickColors(i, light: false).red,
  ];

  final Color back;

  /// El color principal; rojo si no se cambia.
  final Color red;
  final Color ink;
  final Color dim;
  final Color onRed;
}

/// Pantalla del modo rapido: el gato corriendo, las tareas elegidas y una
/// luz roja que respira despacio, como una alarma sin sonido.
class QuickPage extends StatefulWidget {
  const QuickPage({super.key});

  @override
  State<QuickPage> createState() => _QuickPageState();
}

class _QuickPageState extends State<QuickPage> with TickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
    value: 0.5,
  );

  /// Modo RGB: recorre todos los tonos. Se redibuja solo cada 3 grados.
  late final AnimationController _rgb = AnimationController(vsync: this)
    ..addListener(() {
      final hue = (_rgb.value * 120).floor() * 3.0;
      if (hue != _hue) setState(() => _hue = hue);
    });
  double _hue = 0;

  @override
  void initState() {
    super.initState();
    if (context.read<AppSettings>().on(Flag.quickAwake)) ScreenAwake.set(true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final settings = context.read<AppSettings>();
    _breath.duration = Duration(
      milliseconds: const [4200, 2600, 1400][settings.pick(Pick.quickPace)],
    );
    if (MediaQuery.disableAnimationsOf(context) ||
        settings.pick(Pick.quickGlow) == 0) {
      _breath.stop();
    } else if (!_breath.isAnimating) {
      _breath.repeat(reverse: true);
    }
    _rgb.duration = Duration(
      seconds: const [16, 9, 5][settings.pick(Pick.quickPace)],
    );
    if (MediaQuery.disableAnimationsOf(context) ||
        !settings.on(Flag.quickRgb)) {
      _rgb.stop();
    } else if (!_rgb.isAnimating) {
      _rgb.repeat();
    }
  }

  @override
  void dispose() {
    ScreenAwake.set(false);
    _breath.dispose();
    _rgb.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final p = context.palette;
    final quick = context.watch<QuickMode>();
    final settings = context.watch<AppSettings>();
    final glow = const [0.0, 1.0, 1.7][settings.pick(Pick.quickGlow)];
    final clock = settings.pick(Pick.quickClock);
    final rgb = settings.on(Flag.quickRgb);
    final c = rgb
        ? QuickColors.hue(_hue, light: quick.light)
        : QuickColors(settings.pick(Pick.quickColor), light: quick.light);
    final progress = quick.progress;
    final free = progress.canLeave;

    // Lo que se ve en la lista; las ocultas siguen contando.
    var shown = progress.tasks;
    if (settings.on(Flag.quickHideDone) || settings.on(Flag.quickOne)) {
      shown = shown.where((t) => !t.done).toList();
    }
    if (settings.on(Flag.quickOne)) shown = shown.take(1).toList();

    final status = free
        ? t.t('quick_free')
        : t.t(progress.missing == 1 ? 'quick_missing_one' : 'quick_missing', {
            'count': progress.missing,
          });

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Kanji('急', size: 24, color: c.red),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                t.t('quick_title'),
                style: uiText(p, 22, color: c.ink),
              ),
            ),
            IconButton(
              tooltip: t.t('quick_background'),
              onPressed: () => quick.setLight(!quick.light),
              icon: Icon(Icons.contrast_rounded, color: c.red),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (clock != 0) ...[
          _Clock(
            since: quick.startedAt,
            minutes: clock == 1 ? null : clock,
            color: c.red,
          ),
          const SizedBox(height: 4),
        ],
        if (settings.on(Flag.quickCat))
          AsciiCat.running(
            done: progress.done,
            moving: settings.catMoves,
            speed: settings.pick(Pick.quickSpeed),
            color: c.red,
            sceneColor: c.dim,
          ),
        const SizedBox(height: 20),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progress.ratio,
            minHeight: 12,
            color: c.red,
            backgroundColor: c.red.withValues(alpha: 0.2),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '${progress.done} / ${progress.total}',
          textAlign: TextAlign.center,
          style: uiText(p, 20, color: c.dim),
        ),
        const SizedBox(height: 16),
      ],
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value:
          (quick.light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
              .copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: c.back,
        body: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: FadeTransition(
                  opacity: CurvedAnimation(
                    parent: _breath,
                    curve: Curves.easeInOut,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        radius: 1.1,
                        colors: [
                          c.red.withValues(alpha: 0),
                          c.red.withValues(
                            alpha: (quick.light ? 0.2 : 0.34) * glow,
                          ),
                        ],
                        stops: const [0.45, 1],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                          children: [
                            header,
                            for (final (i, task) in shown.indexed)
                              Padding(
                                key: ValueKey(task.id),
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _QuickTile(
                                  task: task,
                                  // Cada una va un poco adelante: la
                                  // luz baja como ola.
                                  colors: rgb
                                      ? QuickColors.hue(
                                          (_hue + (i + 1) * 30) % 360,
                                          light: quick.light,
                                        )
                                      : c,
                                  onTap: () => quick.toggle(task.id),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              status,
                              textAlign: TextAlign.center,
                              style: uiText(p, 18, color: c.ink),
                            ),
                            const SizedBox(height: 10),
                            FilledButton.icon(
                              onPressed: free ? quick.leave : null,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(52),
                                backgroundColor: c.red,
                                foregroundColor: c.onRed,
                                disabledBackgroundColor: c.red.withValues(
                                  alpha: 0.16,
                                ),
                                disabledForegroundColor: c.dim,
                                textStyle: uiText(p, 20),
                              ),
                              icon: Icon(
                                free
                                    ? Icons.lock_open_rounded
                                    : Icons.lock_rounded,
                              ),
                              label: Text(
                                t.t('quick_leave'),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.task,
    required this.colors,
    required this.onTap,
  });

  final Task task;
  final QuickColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return Semantics(
      checked: task.done,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: task.done ? c.red.withValues(alpha: 0.14) : c.back,
            border: Border.all(
              color: c.red.withValues(alpha: task.done ? 0.3 : 1),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Icon(
                task.done
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: c.red,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  task.text,
                  style:
                      uiText(
                        context.palette,
                        21,
                        color: task.done ? c.dim : c.ink,
                      ).copyWith(
                        decoration: task.done
                            ? TextDecoration.lineThrough
                            : null,
                        decorationColor: c.dim,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tiempo de la sesion, grande como en un reloj de alarma: hacia arriba, o
/// hacia atras si hay [minutes]. Al llegar a cero solo se queda ahi.
class _Clock extends StatefulWidget {
  const _Clock({
    required this.since,
    required this.minutes,
    required this.color,
  });

  final int? minutes;

  final DateTime? since;
  final Color color;

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final since = widget.since;
    var d = since == null ? Duration.zero : DateTime.now().difference(since);
    // Por si cambio la hora del telefono.
    if (d.isNegative) d = Duration.zero;
    if (widget.minutes case final m?) {
      final left = Duration(minutes: m) - d;
      d = left.isNegative ? Duration.zero : left;
    }
    String two(int n) => '$n'.padLeft(2, '0');
    final text = [
      if (d.inHours > 0) '${d.inHours}',
      two(d.inMinutes % 60),
      two(d.inSeconds % 60),
    ].join(':');

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontFamily: 'VT323',
          fontSize: 92,
          height: 1,
          color: widget.color,
        ),
      ),
    );
  }
}
