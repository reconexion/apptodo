import 'package:flutter/material.dart';

import '../theme/app_font.dart';
import '../theme/app_theme.dart';
import 'ui_kit.dart';

/// Letras disponibles, cada una escrita con ella misma.
class FontPicker extends StatelessWidget {
  const FontPicker({
    super.key,
    required this.value,
    required this.defaultLabel,
    required this.onChanged,
  });

  /// Id de la letra, o vacio para la opcion por defecto.
  final String value;
  final String defaultLabel;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;

    Widget option(String id, String label, AppFont? font) {
      final selected = id == value;
      return Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(id),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(c.corner(10)),
              color: selected ? c.accent : c.field,
              border: Border.all(color: selected ? c.accentDark : c.edge),
            ),
            child: Text(
              label,
              style: uiText(
                c,
                19,
                font: font,
                color: selected ? c.onAccent : c.ink,
              ),
            ),
          ),
        ),
      );
    }

    final options = [
      option('', defaultLabel, null),
      for (final f in AppFont.all) option(f.id, f.label, f),
    ];

    return LayoutBuilder(
      builder: (context, box) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (i, o) in options.indexed)
            SizedBox(
              width: i == 0 ? box.maxWidth : (box.maxWidth - 8) / 2,
              child: o,
            ),
        ],
      ),
    );
  }
}
