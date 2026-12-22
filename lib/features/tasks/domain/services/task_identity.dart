import '../entities/task.dart';

final RegExp _spaces = RegExp(r'\s+');

/// Dos tareas son la misma si su texto coincide sin importar mayusculas
/// ni espacios de mas.
String taskKey(String text) =>
    text.trim().replaceAll(_spaces, ' ').toLowerCase();

/// Por cada tarea repetida, el id de la que se conserva (la primera).
Map<int, int> duplicateTargets(Iterable<Task> tasks) {
  final kept = <String, int>{};
  final targets = <int, int>{};
  for (final t in tasks) {
    final id = kept.putIfAbsent(taskKey(t.text), () => t.id);
    if (id != t.id) targets[t.id] = id;
  }
  return targets;
}
