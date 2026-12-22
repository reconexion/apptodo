import '../../../tasks/domain/entities/task.dart';
import '../../../tasks/domain/entities/task_tab.dart';
import '../../../tasks/domain/services/task_backup_codec.dart';
import '../entities/mission.dart';

/// Mision leida de un respaldo. Las tareas van por texto, porque los ids
/// cambian de un telefono a otro.
class MissionDraft {
  MissionDraft(this.title);

  final String title;
  final List<String> description = [];
  final List<String> taskLines = [];
}

/// Misiones en texto plano:
///
///     >> Titulo
///     > lo que se hara
///     [ ] {Categoria} tarea
class MissionBackupCodec {
  const MissionBackupCodec(this._tasks);

  final TaskBackupCodec _tasks;

  String encode(List<Mission> missions, List<Task> tasks, List<TaskTab> tabs) {
    final byId = {for (final t in tasks) t.id: t};
    final names = {for (final t in tabs) t.id: t.name};
    final buffer = StringBuffer();
    for (final m in missions) {
      buffer.writeln('>> ${m.title}');
      if (m.description.isNotEmpty) {
        for (final line in m.description.split('\n')) {
          buffer.writeln('> $line');
        }
      }
      for (final id in m.taskIds) {
        final t = byId[id];
        if (t != null) buffer.writeln(_tasks.encodeTask(t, names));
      }
      buffer.writeln();
    }
    return buffer.toString().trimRight();
  }

  /// Separa un respaldo en su parte de tareas y sus misiones: todo lo que
  /// sigue al primer ">>" es de misiones.
  ({String tasks, List<MissionDraft> missions}) split(String raw) {
    final before = <String>[];
    final drafts = <MissionDraft>[];
    for (final rawLine in raw.split('\n')) {
      final line = rawLine.trim();
      if (line.startsWith('>>') && line.substring(2).trim().isNotEmpty) {
        drafts.add(MissionDraft(line.substring(2).trim()));
      } else if (drafts.isEmpty) {
        before.add(rawLine);
      } else if (line.startsWith('>')) {
        drafts.last.description.add(line.substring(1).trim());
      } else if (line.isNotEmpty && !line.startsWith('#')) {
        drafts.last.taskLines.add(line);
      }
    }
    return (tasks: before.join('\n'), missions: drafts);
  }

  /// Texto de una tarea, sin casilla ni categorias.
  String textOf(String taskLine) => _tasks.decode(taskLine).tasks.first.text;
}
