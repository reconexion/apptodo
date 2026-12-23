import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/options.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../viewmodels/quick_mode.dart';
import '../widgets/add_task_row.dart';
import '../widgets/category_bar.dart';

Future<void> openQuickSetup(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const QuickSetupPage()));

/// Antes de empezar el modo rapido: se escriben las tareas que se haran.
/// Si se sale sin empezar, ahi siguen al volver.
class QuickSetupPage extends StatelessWidget {
  const QuickSetupPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final t = context.t;
    final quick = context.watch<QuickMode>();
    final max = context.watch<AppSettings>().pick(Pick.quickMax);
    final tasks = quick.tasks;
    final empty = tasks.isEmpty;

    final summary = empty
        ? t.t('quick_none')
        : t.t('quick_goal', {
            'total': tasks.length,
            'needed': quick.progress.needed,
          });

    return Scaffold(
      backgroundColor: c.panel,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: t.t('close'),
                            onPressed: () => Navigator.of(context).pop(),
                            icon: Icon(Icons.arrow_back_rounded, color: c.ink),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              t.t('quick_which'),
                              style: uiText(c, 26),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        t.t('quick_hint'),
                        style: uiText(c, 18, color: c.inkDim),
                      ),
                      const SizedBox(height: 16),
                      if (quick.full)
                        Text(
                          t.t('quick_full', {'count': max}),
                          style: uiText(c, 19),
                        )
                      else
                        AddTaskRow(onSubmit: quick.add),
                      const SizedBox(height: 8),
                      if (!empty)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                t.t('quick_count', {
                                  'count': max == 0
                                      ? tasks.length
                                      : '${tasks.length}/$max',
                                }),
                                style: uiText(c, 18, color: c.inkDim),
                              ),
                            ),
                            TextButton(
                              onPressed: quick.clear,
                              child: Text(
                                t.t('quick_clear'),
                                style: uiText(
                                  c,
                                  18,
                                  color: readableOn(c.accent, c.panel),
                                ),
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 4),
                      for (final task in tasks)
                        Padding(
                          key: ValueKey(task.id),
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 56),
                            padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(c.corner(12)),
                              color: c.tileBottom,
                              border: Border.all(color: c.edge, width: 1.5),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(task.text, style: uiText(c, 20)),
                                ),
                                IconButton(
                                  tooltip: t.t('quick_remove'),
                                  onPressed: () => quick.remove(task.id),
                                  icon: Icon(
                                    Icons.close_rounded,
                                    color: c.inkDim,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: c.edge)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          summary,
                          textAlign: TextAlign.center,
                          style: uiText(c, 18, color: c.inkDim),
                        ),
                        const SizedBox(height: 10),
                        Semantics(
                          button: true,
                          enabled: !empty,
                          child: IgnorePointer(
                            ignoring: empty,
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 180),
                              opacity: empty ? 0.4 : 1,
                              child: UiButton(
                                label: t.t('quick_start'),
                                icon: Icons.bolt_rounded,
                                onTap: () {
                                  Navigator.of(context).pop();
                                  quick.start();
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
