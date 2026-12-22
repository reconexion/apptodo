import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apps/features/missions/domain/entities/mission.dart';
import 'package:apps/features/missions/domain/services/mission_backup_codec.dart';
import 'package:apps/features/tasks/data/datasources/task_local_data_source.dart';
import 'package:apps/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:apps/features/tasks/domain/services/task_backup_codec.dart';
import 'package:apps/features/tasks/domain/usecases/import_tasks.dart';

const _codec = TaskBackupCodec();

Future<TaskRepositoryImpl> _repo([Map<String, Object> saved = const {}]) async {
  SharedPreferences.setMockInitialValues(saved);
  return TaskRepositoryImpl(
    SharedPrefsTaskLocalDataSource(await SharedPreferences.getInstance()),
  );
}

void main() {
  test('agregar una tarea repetida no la duplica', () async {
    final repo = await _repo();
    await repo.addTab('Casa');
    await repo.addTab('Trabajo');
    await repo.addTask('Comprar leche', {1});
    await repo.toggleTask(1);
    final s = await repo.addTask('  comprar   LECHE ', {2});

    expect(s.tasks, hasLength(1));
    expect(s.tasks.single.tabIds, {1, 2});
    expect(s.tasks.single.done, isFalse);
  });

  test('importar dos veces el mismo respaldo no duplica ni cambia', () async {
    final repo = await _repo();
    await repo.addTab('Casa');
    await repo.addTab('Vacia');
    await repo.addTask('uno', {1});
    await repo.addTask('suelta', {});
    await repo.toggleTask(1);
    final before = await repo.load();
    final text = _codec.encode(before.tabs, before.tasks);
    final r = await ImportTasks(repo, _codec)(text, intoTabId: 1);

    expect(r.read, 2);
    expect(r.snapshot.tasks, before.tasks);
    expect(r.snapshot.tabs, before.tabs);
  });

  test('el respaldo conserva colores en un telefono nuevo', () async {
    final a = await _repo();
    await a.addTab('Casa');
    await a.setTabFont(1, 'vt323');
    final s = await a.setTabColor(1, 0xFF123456);
    final text = _codec.encode(s.tabs, (await a.addTask('x', {1})).tasks);

    final b = await _repo();
    final r = await ImportTasks(b, _codec)(text, intoTabId: 0);
    expect(r.snapshot.tabs.single.name, 'Casa');
    expect(r.snapshot.tabs.single.color, 0xFF123456);
    expect(r.snapshot.tabs.single.font, 'vt323');
  });

  test('categorias guardadas sin color reciben colores distintos', () async {
    final repo = await _repo({
      'todoapp.tabs':
          '[${[for (var i = 1; i <= 30; i++) '{"id":$i,"name":"c$i"}'].join(',')}]',
    });
    final colors = (await repo.load()).tabs.map((t) => t.color).toSet();
    expect(colors, hasLength(30));
    expect(colors, isNot(contains(0)));
  });

  test('unir repetidas junta categorias y deja pendiente', () async {
    final repo = await _repo({
      'todoapp.tabs': '[{"id":1,"name":"A"},{"id":2,"name":"B"}]',
      'todoapp.tasks':
          '[{"id":5,"text":"Leer","tabIds":[1],"done":true},'
          '{"id":6,"text":"leer ","tabIds":[2],"done":false}]',
    });
    final s = await repo.mergeDuplicates();
    expect(s.tasks.single.id, 5);
    expect(s.tasks.single.tabIds, {1, 2});
    expect(s.tasks.single.done, isFalse);
  });

  test('las misiones van y vuelven en texto', () async {
    const codec = MissionBackupCodec(_codec);
    final repo = await _repo();
    await repo.addTab('Escuela');
    await repo.addTask('Estudiar', {1});
    final s = await repo.addTask('Dormir', {});
    const m = Mission(
      id: 1,
      title: 'Examenes',
      description: 'linea 1\nlinea 2',
      taskIds: {1, 2},
    );
    final full =
        '${_codec.encode(s.tabs, s.tasks)}\n\n'
        '${codec.encode([m], s.tasks, s.tabs)}';
    final parts = codec.split(full);

    expect(_codec.decode(parts.tasks).tasks, hasLength(2));
    final d = parts.missions.single;
    expect(d.title, 'Examenes');
    expect(d.description.join('\n'), 'linea 1\nlinea 2');
    expect(d.taskLines.map(codec.textOf), ['Estudiar', 'Dormir']);
  });
}
