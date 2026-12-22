import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/kaomoji/kanji.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/font_picker.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../domain/entities/task_tab.dart';
import '../../domain/services/tab_colors.dart';
import '../viewmodels/tasks_view_model.dart';
import 'category_bar.dart';

/// Color (sugerido o propio) y letra de una categoria.
Future<void> showCategoryColorSheet(BuildContext context, TaskTab tab) =>
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ColorSheet(tab: tab),
    );

class _ColorSheet extends StatefulWidget {
  const _ColorSheet({required this.tab});

  final TaskTab tab;

  @override
  State<_ColorSheet> createState() => _ColorSheetState();
}

class _ColorSheetState extends State<_ColorSheet> {
  static const _minLight = 0.3;
  static const _maxLight = 0.8;

  late int _color = widget.tab.color;
  late String _font = widget.tab.font;
  late double _hue;
  late double _light;

  @override
  void initState() {
    super.initState();
    _syncSliders();
  }

  void _syncSliders() {
    final hsl = HSLColor.fromColor(Color(_color));
    _hue = hsl.hue;
    _light = hsl.lightness.clamp(_minLight, _maxLight);
  }

  void _save() => context.read<TasksViewModel>().recolor(widget.tab.id, _color);

  void _pick(int color) {
    setState(() {
      _color = color;
      _syncSliders();
    });
    _save();
  }

  void _mix() =>
      _color = HSLColor.fromAHSL(1, _hue, 0.7, _light).toColor().toARGB32();

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final t = context.t;
    final count = context.watch<TasksViewModel>().countIn(widget.tab.id);

    Widget slider(
      String label,
      double value,
      double min,
      double max,
      ValueChanged<double> onChanged,
    ) => Row(
      children: [
        SizedBox(
          width: 72,
          child: Text(label, style: uiText(c, 18, color: c.inkDim)),
        ),
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            activeColor: Color(_color),
            inactiveColor: c.edge,
            onChanged: (v) => setState(() {
              onChanged(v);
              _mix();
            }),
            onChangeEnd: (_) => _save(),
          ),
        ),
      ],
    );

    return UiSheet(
      title: t.t('color_title', {'name': widget.tab.name}),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Asi queda en la lista y cuando esta abierta.
            Row(
              children: [
                for (final active in [false, true]) ...[
                  if (active) const SizedBox(width: 8),
                  Expanded(
                    child: CategoryCell(
                      name: widget.tab.name,
                      kanji: kanjiFor(widget.tab.name, widget.tab.id),
                      color: _color,
                      font: _font,
                      count: count,
                      active: active,
                      onTap: () {},
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final color in kTabColors)
                  GestureDetector(
                    onTap: () => _pick(color),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(color),
                      ),
                      child: color == _color
                          ? Icon(Icons.check, color: onColor(Color(color)))
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            slider(t.t('color_hue'), _hue, 0, 360, (v) => _hue = v),
            slider(
              t.t('color_light'),
              _light,
              _minLight,
              _maxLight,
              (v) => _light = v,
            ),
            const SizedBox(height: 16),
            Text(t.t('settings_font'), style: uiText(c, 21)),
            const SizedBox(height: 10),
            FontPicker(
              value: _font,
              defaultLabel: t.t('font_app'),
              onChanged: (id) {
                setState(() => _font = id);
                context.read<TasksViewModel>().setTabFont(widget.tab.id, id);
              },
            ),
          ],
        ),
      ),
    );
  }
}
