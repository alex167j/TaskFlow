import 'dart:io';

import 'package:taskflow/features/tasks/data/task.dart';
import 'package:taskflow/features/tasks/data/task_api_service.dart';

/// Comprobación manual del CRUD contra la API de práctica.
/// Uso: dart run tool/smoke_crud.dart
Future<void> main() async {
  final service = TaskApiService();
  final before = await service.fetchTasks();
  stdout.writeln('GET listado: ${before.length} tareas');

  final task = Task(
    id: 990,
    title: 'Verificación del CRUD',
    description: 'Entrada temporal creada por el script de comprobación.',
    priority: TaskPriority.medium,
    status: TaskStatus.pending,
    userId: 1,
  );

  try {
    await service.deleteTask(task.id);
  } catch (_) {
    // La entrada puede no existir todavía.
  }

  await service.createTask(task);
  final afterCreate = await service.fetchTasks();
  stdout.writeln(
    'POST: ${afterCreate.where((item) => item.id == task.id).length} coincidencia',
  );

  final completed = Task(
    id: task.id,
    title: 'Verificación del CRUD (editada)',
    description: task.description,
    priority: TaskPriority.high,
    status: TaskStatus.completed,
    userId: 1,
  );
  await service.updateTask(completed);
  final afterUpdate = await service.fetchTasks();
  final saved = afterUpdate.firstWhere((item) => item.id == task.id);
  stdout.writeln(
    'PATCH: estado=${saved.status.name}, prioridad=${saved.priority.name}',
  );

  await service.deleteTask(task.id);
  final afterDelete = await service.fetchTasks();
  stdout.writeln(
    'DELETE: quedan ${afterDelete.where((item) => item.id == task.id).length} coincidencias',
  );
}
