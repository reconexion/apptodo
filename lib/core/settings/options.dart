import '../l10n/app_strings.dart';
import 'cat_place.dart';

/// Ajustes de si o no. El texto de cada uno es 'opt_' + nombre.
enum Flag {
  // Pantalla principal.
  summary(true),
  kaomoji(true),
  cat(true),
  stats(true),
  missions(true),
  focus(true),
  quick(true),
  categories(true),
  kanji(true),
  hideDone(false),
  openAll(false),
  tags(true),
  decor(true),
  motion(true),
  confirmDelete(false),
  focusTime(true),
  celebrate(true),

  // General.
  haptics(true),
  missionMusic(true),

  // Modo rapido.
  quickRgb(false),
  quickCat(true),
  quickOne(false),
  quickHideDone(false),
  quickSound(false),
  quickAwake(false);

  const Flag(this.initial);

  final bool initial;

  static const home = [
    summary,
    kaomoji,
    cat,
    stats,
    missions,
    focus,
    quick,
    categories,
    kanji,
  ];
}

/// Ajustes de elegir un valor de una lista corta.
enum Pick {
  textSize([85, 100, 115, 130], 100),
  categoryMax([4, 6, 10, 0], 6),
  categoryColumns([1, 2], 2),
  categoryNav([0, 1, 2], 0),
  sort([0, 1, 2, 3], 0),
  density([0, 1, 2], 1),
  volume([25, 50, 75, 100], 100),
  focusColor([0, 1, 2, 3, 4, 5], 5),
  catPlace([0, 1, 2, 3, 4, 5, 6, 7], 0),
  catSpeed([0, 1, 2], 1),

  // Modo rapido.
  quickGoal([40, 50, 60, 80, 100], 60),
  quickMax([3, 5, 10, 0], 0),
  quickColor([0, 1, 2, 3, 4, 5], 0),
  quickGlow([0, 1, 2], 1),
  quickPace([0, 1, 2], 1),
  quickClock([0, 1, 10, 25, 45], 1),
  quickSpeed([0, 1, 2], 1);

  const Pick(this.choices, this.initial);

  final List<int> choices;
  final int initial;

  String label(AppStrings t, int value) => switch (this) {
    textSize || volume || quickGoal => '$value%',
    categoryMax || quickMax => value == 0 ? t.t('opt_all') : '$value',
    categoryColumns => '$value',
    categoryNav => t.t('opt_nav_$value'),
    density => t.t('opt_density_$value'),
    sort => t.t('opt_sort_$value'),
    catPlace =>
      value == 0
          ? t.t('opt_travel')
          : t.t('place_${CatPlace.values[value - 1].name}'),
    catSpeed ||
    quickPace ||
    quickSpeed => t.t(const ['opt_slow', 'opt_normal', 'opt_fast'][value]),
    quickGlow => t.t(const ['opt_off', 'opt_soft', 'opt_strong'][value]),
    quickColor || focusColor => t.t('opt_color_$value'),
    quickClock => switch (value) {
      0 => t.t('opt_off'),
      1 => t.t('opt_clock_up'),
      _ => '$value min',
    },
  };
}
