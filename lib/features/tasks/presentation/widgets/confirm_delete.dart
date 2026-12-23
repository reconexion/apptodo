import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui_kit.dart';

/// Pregunta antes de borrar una tarea. true si se acepta.
Future<bool> confirmDelete(BuildContext context, String text) async =>
    await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        final t = context.t;
        return UiSheet(
          title: t.t('task_delete_title'),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(text, style: uiText(context.palette, 20)),
                const SizedBox(height: 18),
                UiButton(
                  label: t.t('task_delete_yes'),
                  icon: Icons.delete_rounded,
                  onTap: () => Navigator.of(context).pop(true),
                ),
                const SizedBox(height: 10),
                UiButton(
                  secondary: true,
                  label: t.t('task_delete_no'),
                  onTap: () => Navigator.of(context).pop(false),
                ),
              ],
            ),
          ),
        );
      },
    ) ??
    false;
