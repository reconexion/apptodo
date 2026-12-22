/// Una categoria con nombre y color editables.
class TaskTab {
  const TaskTab({
    required this.id,
    required this.name,
    this.color = 0,
    this.font = '',
  });

  final int id;
  final String name;

  /// ARGB. 0 significa "sin asignar": el repositorio le da uno libre.
  final int color;

  /// Id de su letra; vacio usa la de la app.
  final String font;

  @override
  bool operator ==(Object other) =>
      other is TaskTab &&
      other.id == id &&
      other.name == name &&
      other.color == color &&
      other.font == font;

  @override
  int get hashCode => Object.hash(id, name, color, font);
}
