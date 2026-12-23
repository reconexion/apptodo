import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/kaomoji/kanji.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui_kit.dart';

/// Titulo, buscar y configuracion.
class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    required this.searching,
    required this.onSearch,
    required this.onSettings,
  });

  final bool searching;
  final VoidCallback onSearch;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final t = context.t;
    final tab = isWii(context) && !c.flat && !c.xbox && !c.framed;

    final own = context.watch<AppSettings>().title;
    final font = AppFonts.title(c);
    // Barra azul de ventana.
    final bar = c.skin == Skin.bevel;

    final title = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          Text(
            own.isEmpty ? t.t('brand') : own,
            style: font != null
                ? uiText(
                    c,
                    c.gothic ? 42 : 31,
                    font: font,
                    color: bar ? Colors.white : null,
                  )
                : uiText(c, 31, color: c.xbox ? c.accent : c.ink),
          ),
          const SizedBox(width: 8),
          Kanji('予定', size: 13, color: bar ? Colors.white : c.inkFaint),
        ],
      ),
    );

    return Row(
      children: [
        Expanded(
          child: tab
              ? CustomPaint(
                  painter: _TitleTabPainter(c),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 9, 44, 9),
                    child: title,
                  ),
                )
              : bar
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        c.accentDark,
                        Color.lerp(c.accentDark, c.accentLight, 0.45)!,
                      ],
                    ),
                  ),
                  child: title,
                )
              : title,
        ),
        const SizedBox(width: 12),
        UiIconButton(
          icon: searching ? Icons.close_rounded : Icons.search_rounded,
          label: t.t(searching ? 'close' : 'search_open'),
          onTap: onSearch,
        ),
        const SizedBox(width: 8),
        UiIconButton(
          icon: Icons.settings_rounded,
          label: t.t('settings_title'),
          onTap: onSettings,
        ),
      ],
    );
  }
}

/// Pestana con el lado derecho en diagonal larga, como una carpeta.
class _TitleTabPainter extends CustomPainter {
  _TitleTabPainter(this.c);

  final AppPalette c;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const r = 18.0;
    final taper = (w * 0.22).clamp(24.0, 80.0);

    final path = Path()
      ..moveTo(r, 0)
      ..lineTo(w - taper - 10, 0)
      ..quadraticBezierTo(w - taper + 4, 0, w - taper + 14, h * 0.18)
      ..lineTo(w - 8, h * 0.88)
      ..quadraticBezierTo(w, h, w - 14, h)
      ..lineTo(r, h)
      ..arcToPoint(Offset(0, h - r), radius: const Radius.circular(r))
      ..lineTo(0, r)
      ..arcToPoint(const Offset(r, 0), radius: const Radius.circular(r))
      ..close();

    canvas.drawShadow(path, c.shadow, 3, false);

    final rect = Offset.zero & size;
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.tileTop, c.tileBottom],
        ).createShader(rect),
    );
    canvas.save();
    canvas.clipPath(path);
    final top = Rect.fromLTWH(0, 0, w, h * 0.5);
    canvas.drawRect(
      top,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.sheen, c.sheen.withValues(alpha: 0)],
        ).createShader(top),
    );
    canvas.restore();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = c.edge,
    );
  }

  @override
  bool shouldRepaint(covariant _TitleTabPainter old) => old.c != c;
}
