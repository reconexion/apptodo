import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../theme/app_font.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../theme/gloss.dart';

/// Piezas visuales compartidas que se adaptan al estilo del tema:
/// brillantes en Wii, planas con borde en retro.

bool isWii(BuildContext context) => context.palette.style == UiStyle.wii;

/// Etiqueta pequena en mayusculas (encabezados de seccion).
TextStyle uiLabel(AppPalette c) => TextStyle(
  fontFamily: AppFonts.display,
  fontSize: AppFonts.ds(9),
  fontWeight: FontWeight.w800,
  letterSpacing: AppFonts.track(3.2),
  color: c.engrave,
);

/// Texto principal (titulos de mision, tareas).
TextStyle uiText(AppPalette c, double size, {Color? color, AppFont? font}) {
  final f = font ?? AppFonts.body;
  return TextStyle(
    fontFamily: f.family,
    fontSize: size * f.scale,
    fontWeight: f.weight,
    height: 1.15,
    color: color ?? c.ink,
  );
}

/// Tarjeta: Gloss en Wii, caja con borde en retro.
class UiPanel extends StatelessWidget {
  const UiPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.highlight = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Resalta con el color de acento (mision completada).
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;

    if (isWii(context)) {
      return Gloss(
        radius: 22,
        top: highlight
            ? Color.alphaBlend(
                c.sheen.withValues(alpha: c.sheen.a * 0.4),
                c.chipActive,
              )
            : null,
        bottom: highlight ? c.chipActive : null,
        border: highlight ? c.accentLight : null,
        borderWidth: highlight ? 2 : 1.2,
        glow: highlight ? c.halo : null,
        padding: padding,
        child: child,
      );
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: highlight ? c.accentDark : c.edge),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: highlight
              ? [c.chipActive, c.chipActive]
              : [c.tileTop, c.tileBottom],
        ),
      ),
      child: child,
    );
  }
}

/// Barra de avance de una mision.
class UiMeter extends StatelessWidget {
  const UiMeter({super.key, required this.ratio, this.height = 10});

  final double ratio;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final wii = isWii(context);
    final radius = BorderRadius.circular(wii ? height / 2 : 3);

    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: radius,
        color: wii ? c.meterTrack : c.fieldDeep,
        border: Border.all(color: wii ? c.meterTrackEdge : c.edge),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Align(
          alignment: Alignment.centerLeft,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: ratio.clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 600),
            curve: wii ? Curves.easeOutBack : Curves.easeOutCubic,
            builder: (context, v, _) => FractionallySizedBox(
              widthFactor: v.clamp(0.0, 1.0),
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: LinearGradient(
                    begin: wii ? Alignment.topCenter : Alignment.centerLeft,
                    end: wii ? Alignment.bottomCenter : Alignment.centerRight,
                    colors: [c.accentLight, c.accent, c.accentDark],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Boton principal.
class UiButton extends StatelessWidget {
  const UiButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.secondary = false,
  });

  final String label;

  /// Sin relleno de acento, para acciones de menor peso.
  final bool secondary;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final wii = isWii(context);
    final ink = secondary ? c.ink : c.onAccent;

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 20, color: ink),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppFonts.display,
              fontSize: AppFonts.ds(wii ? 15 : 12),
              fontWeight: FontWeight.w800,
              letterSpacing: AppFonts.track(2),
              color: ink,
            ),
          ),
        ),
      ],
    );

    if (wii) {
      return Pressable(
        onTap: onTap,
        child: Gloss(
          radius: 24,
          top: secondary ? null : c.accentLight,
          bottom: secondary ? null : c.accent,
          border: secondary ? null : c.accentDark,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          child: Center(child: content),
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: secondary ? c.edge : c.accentDark),
          color: secondary ? c.field : c.accent,
        ),
        child: Center(child: content),
      ),
    );
  }
}

/// Entrada animada solo en estilo Wii (retro se queda quieto, como antes).
Widget uiEntrance(BuildContext context, int index, Widget child) =>
    isWii(context)
    ? Entrance(delay: Entrance.stagger(index), child: child)
    : child;

/// Campo de texto del estilo activo.
class UiField extends StatelessWidget {
  const UiField({
    super.key,
    required this.controller,
    required this.hint,
    this.size = 20,
    this.color,
    this.font,
    this.borderColor,
    this.maxLines = 1,
    this.minLines = 1,
    this.maxLength,
    this.icon,
    this.suffix,
    this.autofocus = false,
    this.action,
    this.onChanged,
    this.onSubmitted,
    this.onTapOutside,
  });

  final TextEditingController controller;
  final String hint;
  final double size;

  /// Texto y contorno; sin indicar, los del tema.
  final Color? color;
  final AppFont? font;
  final Color? borderColor;
  final int maxLines;
  final int minLines;
  final int? maxLength;
  final IconData? icon;
  final Widget? suffix;
  final bool autofocus;
  final TextInputAction? action;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TapRegionCallback? onTapOutside;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final wii = c.style == UiStyle.wii;
    final radius = BorderRadius.circular(c.corner(wii ? 16 : 10));
    final style = uiText(c, size, color: color, font: font);

    return TextField(
      controller: controller,
      maxLines: maxLines,
      minLines: minLines,
      maxLength: maxLength,
      autofocus: autofocus,
      textInputAction: action,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      onTapOutside: onTapOutside,
      style: style,
      cursorColor: c.accent,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: style.copyWith(color: c.inkFaint),
        counterText: '',
        isDense: true,
        filled: true,
        fillColor: c.field,
        prefixIcon: icon == null ? null : Icon(icon, color: c.inkFaint),
        suffixIcon: suffix,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(
            color: borderColor ?? c.edge,
            width: borderColor == null ? 1 : 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(
            color: borderColor ?? (wii ? c.accentLight : c.accentDark),
            width: 2,
          ),
        ),
      ),
    );
  }
}

/// Boton cuadrado de 44 px con solo un icono.
class UiIconButton extends StatelessWidget {
  const UiIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;

  /// Para lectores de pantalla.
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final child = SizedBox(
      width: 44,
      height: 44,
      child: Icon(icon, size: 22, color: c.inkDim),
    );

    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        onTap: onTap,
        child: isWii(context)
            ? Gloss(radius: 22, child: child)
            : DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.edge),
                ),
                child: child,
              ),
      ),
    );
  }
}

/// Opciones excluyentes en una fila, todas del mismo ancho.
class UiChoice<T> extends StatelessWidget {
  const UiChoice({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;

    return Row(
      children: [
        for (final (i, e) in options.entries.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              button: true,
              selected: e.key == value,
              child: GestureDetector(
                onTap: () => onChanged(e.key),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 46),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: e.key == value ? c.accent : c.field,
                    border: Border.all(
                      color: e.key == value ? c.accentDark : c.edge,
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      e.value,
                      style: uiText(
                        c,
                        19,
                        color: e.key == value ? c.onAccent : c.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Marco de las hojas que suben desde abajo: titulo, cerrar y contenido.
class UiSheet extends StatelessWidget {
  const UiSheet({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;

    return Container(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: c.edge),
        color: c.panel,
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
                child: Row(
                  children: [
                    Expanded(child: Text(title, style: uiText(c, 25))),
                    IconButton(
                      tooltip: context.t.t('close'),
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.close, color: c.inkDim),
                    ),
                  ],
                ),
              ),
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}
