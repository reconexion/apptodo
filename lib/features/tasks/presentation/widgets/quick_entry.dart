import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../pages/quick_setup_page.dart';

/// Entrada al modo rapido desde la pantalla principal.
class QuickEntry extends StatelessWidget {
  const QuickEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => openQuickSetup(context),
        child: UiPanel(
          padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
          child: Row(
            children: [
              Icon(Icons.bolt_rounded, color: c.danger, size: 26),
              const SizedBox(width: 12),
              Expanded(
                child: Text(context.t.t('quick_title'), style: uiText(c, 22)),
              ),
              Icon(Icons.chevron_right, color: c.inkFaint, size: 28),
            ],
          ),
        ),
      ),
    );
  }
}
