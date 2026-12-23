import 'package:flutter/material.dart';

import '../../../../core/kaomoji/kanji.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../domain/entities/task_tab.dart';
import '../viewmodels/tasks_view_model.dart';

/// Blanco o negro, el que mejor se lea sobre [background].
Color onColor(Color background) =>
    background.computeLuminance() > 0.3 ? Colors.black : Colors.white;

/// [color] para texto sobre [background]: el mismo tono, aclarado u
/// oscurecido solo lo necesario para que se pueda leer.
Color readableOn(Color color, Color background) {
  final back = background.computeLuminance();
  bool legible(Color c) {
    final l = c.computeLuminance();
    final (hi, lo) = l > back ? (l, back) : (back, l);
    return (hi + 0.05) / (lo + 0.05) >= 4;
  }

  final step = back > 0.4 ? -0.03 : 0.03;
  var hsl = HSLColor.fromColor(color);
  while (!legible(hsl.toColor())) {
    final next = hsl.lightness + step;
    if (next <= 0 || next >= 1) break;
    hsl = hsl.withLightness(next);
  }
  return hsl.toColor();
}

class CategoryDot extends StatelessWidget {
  const CategoryDot({super.key, required this.color, this.size = 10});

  final int color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: Color(color)),
  );
}

/// Pendientes y total de una categoria (o de [kAllTabsId]).
typedef CategoryCount = ({int pending, int total}) Function(int tabId);

/// Categorias en cuadricula de dos columnas, con nombre completo y avance.
/// Si son mas de [max], el resto se abre en una hoja con buscador.
class CategoryBar extends StatelessWidget {
  const CategoryBar({
    super.key,
    required this.tabs,
    required this.activeId,
    required this.countOf,
    required this.onSelect,
    this.max = 6,
    this.columns = 2,
    this.nav = 0,
  });

  final List<TaskTab> tabs;
  final int activeId;

  final CategoryCount countOf;
  final ValueChanged<int> onSelect;

  /// Cuantas se muestran como maximo; 0 para todas.
  final int max;

  final int columns;

  /// 0 cuadricula, 1 flechas, 2 ambas (ver Pick.categoryNav).
  final int nav;

  /// Un lugar a la izquierda o derecha, dando la vuelta al llegar al final.
  void _step(int by) {
    final ids = [kAllTabsId, for (final t in tabs) t.id];
    onSelect(ids[(ids.indexOf(activeId) + by) % ids.length]);
  }

  Widget _arrows(BuildContext context, Widget current) => Row(
    children: [
      UiIconButton(
        icon: Icons.chevron_left_rounded,
        label: context.t.t('category_prev'),
        onTap: () => _step(-1),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: KeyedSubtree(key: ValueKey(activeId), child: current),
        ),
      ),
      const SizedBox(width: 8),
      UiIconButton(
        icon: Icons.chevron_right_rounded,
        label: context.t.t('category_next'),
        onTap: () => _step(1),
      ),
    ],
  );

  bool get _overflows => max > 0 && tabs.length > max;

  /// Las que caben: primero la activa, luego las que tienen pendientes.
  /// Se muestran en el orden del usuario para que no bailen de lugar.
  List<TaskTab> get _shown {
    if (!_overflows) return tabs;
    int rank(TaskTab t) => t.id == activeId
        ? 0
        : countOf(t.id).pending > 0
        ? 1
        : 2;
    final picked = <int>{
      for (var r = 0; r < 3; r++)
        for (final t in tabs)
          if (rank(t) == r) t.id,
    }.take(max).toSet();
    return tabs.where((t) => picked.contains(t.id)).toList();
  }

  Future<void> _openAll(BuildContext context) async {
    final id = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) =>
          CategorySheet(tabs: tabs, activeId: activeId, countOf: countOf),
    );
    if (id != null) onSelect(id);
  }

  @override
  Widget build(BuildContext context) {
    Widget cell(
      int id,
      String name,
      String kanji,
      int? color,
      String font, {
      VoidCallback? onTap,
    }) => CategoryCell(
      font: font,
      name: name,
      kanji: kanji,
      color: color,
      count: countOf(id),
      active: id == activeId,
      onTap: onTap ?? () => onSelect(id),
    );

    // La del centro abre la lista completa.
    Widget arrows() {
      void open() => _openAll(context);
      final tab = tabs.where((t) => t.id == activeId).firstOrNull;
      return _arrows(
        context,
        tab == null
            ? cell(
                kAllTabsId,
                context.t.t('all_tab'),
                '全',
                null,
                '',
                onTap: open,
              )
            : cell(
                tab.id,
                tab.name,
                kanjiFor(tab.name, tab.id),
                tab.color,
                tab.font,
                onTap: open,
              ),
      );
    }

    if (nav == 1) return arrows();

    final all = cell(kAllTabsId, context.t.t('all_tab'), '全', null, '');
    final cells = [
      for (final tab in _shown)
        cell(tab.id, tab.name, kanjiFor(tab.name, tab.id), tab.color, tab.font),
    ];

    return LayoutBuilder(
      builder: (context, box) {
        // Pantalla angosta o letra grande: una sola columna, para no
        // partir palabras.
        final roomy =
            columns > 1 &&
            box.maxWidth / MediaQuery.textScalerOf(context).scale(1) >= 300;
        // Con un numero par de categorias, "Todas" ocupa el renglon entero
        // y no queda ningun hueco.
        final rows = <List<Widget>>[];
        if (!roomy) {
          rows.addAll([
            for (final w in [all, ...cells]) [w],
          ]);
        } else {
          final rest = cells.length.isEven ? cells : [all, ...cells];
          if (cells.length.isEven) rows.add([all]);
          for (var i = 0; i < rest.length; i += 2) {
            rows.add([rest[i], rest[i + 1]]);
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (nav == 2) ...[arrows(), const SizedBox(height: 12)],
            for (final (i, row) in rows.indexed) ...[
              if (i > 0) const SizedBox(height: 8),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (j, w) in row.indexed) ...[
                      if (j > 0) const SizedBox(width: 8),
                      Expanded(child: w),
                    ],
                  ],
                ),
              ),
            ],
            if (_overflows) ...[
              const SizedBox(height: 8),
              UiButton(
                secondary: true,
                label: context.t.t('categories_all', {'count': tabs.length}),
                icon: Icons.search_rounded,
                onTap: () => _openAll(context),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Todas las categorias, con buscador. Devuelve el id elegido.
class CategorySheet extends StatefulWidget {
  const CategorySheet({
    super.key,
    required this.tabs,
    required this.activeId,
    required this.countOf,
  });

  final List<TaskTab> tabs;
  final int activeId;
  final CategoryCount countOf;

  @override
  State<CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends State<CategorySheet> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final t = context.t;
    final q = _search.text.trim().toLowerCase();
    final all = t.t('all_tab');
    // null es "Todas".
    final found = <TaskTab?>[
      if (all.toLowerCase().contains(q)) null,
      ...widget.tabs.where((tab) => tab.name.toLowerCase().contains(q)),
    ];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: UiSheet(
        title: t.t('settings_tabs'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: UiField(
                controller: _search,
                hint: t.t('search_placeholder'),
                icon: Icons.search_rounded,
                action: TextInputAction.search,
                onChanged: (_) => setState(() {}),
              ),
            ),
            if (found.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Text(
                  t.t('empty_search_title'),
                  style: uiText(c, 20, color: c.inkDim),
                ),
              ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                itemCount: found.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final tab = found[i];
                  final id = tab?.id ?? kAllTabsId;
                  return CategoryCell(
                    name: tab?.name ?? all,
                    kanji: tab == null ? '全' : kanjiFor(tab.name, id),
                    color: tab?.color,
                    font: tab?.font ?? '',
                    count: widget.countOf(id),
                    active: id == widget.activeId,
                    onTap: () => Navigator.of(context).pop(id),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asi se ve una categoria: contorno, kanji y nombre de su color. La
/// activa se rellena.
class CategoryCell extends StatelessWidget {
  const CategoryCell({
    super.key,
    required this.name,
    required this.kanji,
    required this.color,
    required this.count,
    required this.active,
    required this.onTap,
    this.font = '',
  });

  /// Id de su letra; vacio usa la de la app.
  final String font;

  final String name;
  final String kanji;
  final int? color;
  final ({int pending, int total}) count;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final own = color == null ? c.accent : Color(color!);
    final ink = !active
        ? readableOn(own, c.chipIdle)
        : color == null
        ? c.onAccent
        : onColor(own);
    final mark = active ? ink : own;
    final ratio = count.total == 0
        ? 0.0
        : (count.total - count.pending) / count.total;

    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(
              c.corner(isWii(context) ? 16 : 9),
            ),
            color: active ? own : c.chipIdle,
            border: Border.all(color: own, width: 1.5),
          ),
          child: Row(
            children: [
              Kanji(kanji, size: 20, color: mark),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      name,
                      style: uiText(
                        c,
                        19,
                        color: ink,
                        font: AppFont.byId(font),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 4,
                              color: mark,
                              backgroundColor: mark.withValues(alpha: 0.25),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${count.pending}',
                          style: uiText(c, 17, color: ink),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Categoria en una linea, para elegir varias a la vez.
class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.name,
    required this.active,
    required this.onTap,
    this.color,
    this.font = '',
  });

  final String name;
  final int? color;
  final String font;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final fill = color == null ? c.accent : Color(color!);
    final ink = !active
        ? readableOn(fill, c.chipIdle)
        : color == null
        ? c.onAccent
        : onColor(fill);

    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: const BoxConstraints(minHeight: 42),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(
              c.corner(isWii(context) ? 22 : 9),
            ),
            color: active ? fill : c.chipIdle,
            border: Border.all(color: fill, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (color != null && !active) ...[
                CategoryDot(color: color!),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  name,
                  style: uiText(c, 19, color: ink, font: AppFont.byId(font)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Categorias de una tarea, bajo su texto.
class CategoryTags extends StatelessWidget {
  const CategoryTags({super.key, required this.tabs});

  final List<TaskTab> tabs;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;

    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        for (final tab in tabs)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CategoryDot(color: tab.color, size: 8),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  tab.name,
                  style: uiText(
                    c,
                    17,
                    font: AppFont.byId(tab.font),
                    color: readableOn(Color(tab.color), c.tileBottom),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
