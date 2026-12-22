import '../../domain/entities/task_tab.dart';

class TaskTabModel extends TaskTab {
  const TaskTabModel({
    required super.id,
    required super.name,
    super.color,
    super.font,
  });

  TaskTabModel copyWith({String? name, int? color, String? font}) =>
      TaskTabModel(
        id: id,
        name: name ?? this.name,
        color: color ?? this.color,
        font: font ?? this.font,
      );

  factory TaskTabModel.fromEntity(TaskTab tab) => TaskTabModel(
    id: tab.id,
    name: tab.name,
    color: tab.color,
    font: tab.font,
  );

  factory TaskTabModel.fromJson(Map<String, dynamic> json) => TaskTabModel(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String? ?? 'SIN NOMBRE',
    color: (json['color'] as num?)?.toInt() ?? 0,
    font: json['font'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'color': color,
    'font': font,
  };
}
