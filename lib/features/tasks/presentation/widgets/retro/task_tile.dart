import 'package:flutter/material.dart';

import '../../../../../core/theme/app_font.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/ui_kit.dart';
import '../../../domain/entities/task.dart';
import '../../../domain/entities/task_tab.dart';
import '../category_bar.dart';

/// Tira de tarea con su LED indicador.
/// Mantener presionada abre el editor de pestanas ligadas.
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.tabs,
    required this.onToggle,
    required this.onDelete,
    required this.onLongPress,
    this.showTabChips = false,
  });

  final Task task;

  /// Todas las pestanas existentes, para resolver los nombres de las ligadas.
  final List<TaskTab> tabs;

  /// Muestra los nombres de las pestanas ligadas debajo del texto.
  /// Util en "TODAS" o cuando la tarea esta en mas de una.
  final bool showTabChips;

  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final linked = tabs.where((tab) => task.tabIds.contains(tab.id)).toList();

    return GestureDetector(
      onTap: onToggle,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.edge),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: task.done
                ? [c.tileDoneTop, c.tileDoneBottom]
                : [c.tileTop, c.tileBottom],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _Led(
                  on: task.done,
                  color: linked.isEmpty ? null : Color(linked.first.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    task.text,
                    style:
                        uiText(
                          c,
                          21,
                          color: task.done ? c.inkDim : c.ink,
                          font: linked.isEmpty
                              ? null
                              : AppFont.byId(linked.first.font),
                        ).copyWith(
                          decoration: task.done
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          decorationColor: c.inkDim,
                        ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onDelete,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.all(11),
                    child: Icon(Icons.close, size: 18, color: c.inkFaint),
                  ),
                ),
              ],
            ),
            if (showTabChips && linked.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(left: 36),
                child: CategoryTags(tabs: linked),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Led extends StatelessWidget {
  const _Led({required this.on, this.color});

  final bool on;

  /// Color de su categoria; sin categoria usa el acento del tema.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final color = this.color ?? c.accent;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
        color: on ? color : c.ledOffBottom.withValues(alpha: 0.35),
      ),
      child: on
          ? Icon(Icons.check_rounded, size: 16, color: onColor(color))
          : null,
    );
  }
}
