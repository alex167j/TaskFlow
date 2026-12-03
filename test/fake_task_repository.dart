import 'package:taskflow/core/task_failure.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/domain/task.dart';

/// Fake en memoria del Repository.
///
/// Implementa el mismo contrato que la app real, pero responde con datos
/// controlados y sin tocar la red. Así las pruebas pueden provocar éxito,
/// vacío o error de forma determinista.
class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository([List<Task>? items]) : items = [...?items];

  final List<Task> items;

  /// Cuando es `true`, `getTasks()` lanza un [TaskFailure] de red.
  bool failOnLoad = false;

  @override
  Future<List<Task>> getTasks() async {
    if (failOnLoad) {
      throw const TaskFailure(TaskFailureKind.network);
    }
    return List.of(items);
  }

  @override
  Future<Task> createTask(Task task) async {
    items.add(task);
    return task;
  }

  @override
  Future<Task> updateTask(Task task) async {
    final index = items.indexWhere((item) => item.id == task.id);
    if (index >= 0) items[index] = task;
    return task;
  }

  @override
  Future<void> deleteTask(int id) async {
    items.removeWhere((task) => task.id == id);
  }
}
