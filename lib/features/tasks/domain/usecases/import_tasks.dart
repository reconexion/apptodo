import '../entities/task_snapshot.dart';
import '../repositories/task_repository.dart';
import '../services/task_backup_codec.dart';

class ImportTasks {
  const ImportTasks(this._repository, this._codec);

  final TaskRepository _repository;
  final TaskBackupCodec _codec;

  /// [read] es cuantas tareas traia el texto, nuevas o no.
  Future<({TaskSnapshot snapshot, int read})> call(
    String raw, {
    required int intoTabId,
  }) async {
    final backup = _codec.decode(raw);
    final snapshot = await _repository.mergeBackup(
      incomingTabs: backup.tabs,
      incomingTasks: backup.tasks,
      intoTabId: intoTabId,
    );
    return (snapshot: snapshot, read: backup.tasks.length);
  }
}
