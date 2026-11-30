import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/features/tasks/data/task.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';

void main() {
  test('LocalTaskRepository implementa el CRUD en memoria', () async {
    final repository = LocalTaskRepository();

    final initial = await repository.getTasks();
    expect(initial, hasLength(5));

    const created = Task(
      id: 9,
      title: 'Tarea nueva',
      description: 'Creada por la prueba',
      priority: TaskPriority.low,
      status: TaskStatus.pending,
      userId: 1,
    );
    await repository.createTask(created);

    final afterCreate = await repository.getTasks();
    expect(afterCreate.where((task) => task.id == 9), hasLength(1));

    const updated = Task(
      id: 9,
      title: 'Tarea actualizada',
      description: 'Editada por la prueba',
      priority: TaskPriority.high,
      status: TaskStatus.completed,
      userId: 1,
    );
    await repository.updateTask(updated);

    final afterUpdate = await repository.getTasks();
    final saved = afterUpdate.firstWhere((task) => task.id == 9);
    expect(saved.title, 'Tarea actualizada');
    expect(saved.status, TaskStatus.completed);

    await repository.deleteTask(9);

    final afterDelete = await repository.getTasks();
    expect(afterDelete.where((task) => task.id == 9), isEmpty);
  });
}
