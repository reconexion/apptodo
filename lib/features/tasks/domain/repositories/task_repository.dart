import '../entities/task.dart';
import '../entities/task_snapshot.dart';
import '../entities/task_tab.dart';

/// Contrato del dominio. La capa de datos decide como cumplirlo.
abstract class TaskRepository {
  Future<TaskSnapshot> load();

  /// Si ya existe una tarea con el mismo texto no crea otra: le suma
  /// [tabIds] y la deja pendiente.
  Future<TaskSnapshot> addTask(String text, Set<int> tabIds);
  Future<TaskSnapshot> toggleTask(int id);
  Future<TaskSnapshot> deleteTask(int id);

  /// Une las tareas repetidas en la primera de cada grupo.
  Future<TaskSnapshot> mergeDuplicates();

  /// Reemplaza el conjunto de pestanas ligadas a una tarea.
  Future<TaskSnapshot> setTaskTabs(int taskId, Set<int> tabIds);

  Future<TaskSnapshot> addTab(String name);
  Future<TaskSnapshot> renameTab(int id, String name);

  Future<TaskSnapshot> setTabColor(int id, int color);
  Future<TaskSnapshot> setTabFont(int id, String font);

  /// Puede dejar 0 pestanas: es un estado valido.
  Future<TaskSnapshot> deleteTab(int id);

  Future<TaskSnapshot> replaceAll(List<TaskTab> tabs, List<Task> tasks);

  /// Agrega tareas sin borrar ni duplicar nada existente. Las que ya
  /// estan conservan su estado y solo suman categorias.
  /// Si [incomingTabs] no esta vacio, cada nombre se resuelve contra una
  /// pestana existente o se crea. Si esta vacio, todo entra en [intoTabId]
  /// (o queda sin categoria si ese id no existe).
  Future<TaskSnapshot> mergeBackup({
    required List<TaskTab> incomingTabs,
    required List<Task> incomingTasks,
    required int intoTabId,
  });
}
