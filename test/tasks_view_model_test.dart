import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/features/tasks/domain/task.dart';
import 'package:taskflow/core/task_failure.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/presentation/tasks_view_model.dart';

import 'fake_task_repository.dart';

/// Repository de prueba: entrega las respuestas en el orden indicado,
/// de modo que una misma prueba puede simular fallo y reintento.
class _FakeTaskRepository implements TaskRepository {
  _FakeTaskRepository(this._responses);

  final List<Future<List<Task>> Function()> _responses;
  int calls = 0;

  @override
  Future<List<Task>> getTasks() {
    final response = _responses[calls];
    calls++;
    return response();
  }

  @override
  Future<Task> createTask(Task task) async => task;

  @override
  Future<Task> updateTask(Task task) async => task;

  @override
  Future<void> deleteTask(int id) async {}
}

/// Repository en memoria para probar las escrituras del ViewModel.
class _CrudTaskRepository implements TaskRepository {
  _CrudTaskRepository([List<Task> initial = const []]) : tasks = [...initial];

  final List<Task> tasks;
  bool failWrites = false;

  void _checkWrite() {
    if (failWrites) throw const TaskFailure(TaskFailureKind.network);
  }

  @override
  Future<List<Task>> getTasks() async => List.unmodifiable(tasks);

  @override
  Future<Task> createTask(Task task) async {
    _checkWrite();
    tasks.add(task);
    return task;
  }

  @override
  Future<Task> updateTask(Task task) async {
    _checkWrite();
    final index = tasks.indexWhere((item) => item.id == task.id);
    if (index == -1) throw StateError('No existe la tarea ${task.id}');
    tasks[index] = task;
    return task;
  }

  @override
  Future<void> deleteTask(int id) async {
    _checkWrite();
    tasks.removeWhere((task) => task.id == id);
  }
}

const _task = Task(
  id: 1,
  title: 'Preparar la exposición',
  description: 'Armar las diapositivas del proyecto integrador.',
  priority: TaskPriority.high,
  status: TaskStatus.pending,
  userId: 1,
);

void main() {
  test('publica carga y después éxito', () async {
    final completer = Completer<List<Task>>();
    final viewModel = TasksViewModel(
      _FakeTaskRepository([() => completer.future]),
    );

    final loading = viewModel.loadTasks();
    expect(viewModel.status, TaskListStatus.loading);
    expect(viewModel.isLoading, isTrue);

    completer.complete(const [_task]);
    await loading;

    expect(viewModel.status, TaskListStatus.success);
    expect(viewModel.isLoading, isFalse);
    expect(viewModel.tasks, hasLength(1));
    expect(viewModel.tasks.first.title, 'Preparar la exposición');
    expect(viewModel.findTask(1)?.title, 'Preparar la exposición');
    expect(viewModel.findTask(null), isNull);
    expect(viewModel.errorMessage, isNull);
  });

  test('lista vacía después de cargar cero tareas', () async {
    final viewModel = TasksViewModel(FakeTaskRepository());

    await viewModel.loadTasks();

    expect(viewModel.status, TaskListStatus.empty);
    expect(viewModel.isEmpty, isTrue);
    expect(viewModel.tasks, isEmpty);
    expect(viewModel.hasError, isFalse);
    expect(viewModel.errorMessage, isNull);
  });

  test('un fallo de carga produce error con mensaje', () async {
    final repository = FakeTaskRepository()..failOnLoad = true;
    final viewModel = TasksViewModel(repository);

    await viewModel.loadTasks();

    expect(viewModel.status, TaskListStatus.error);
    expect(viewModel.hasError, isTrue);
    expect(viewModel.errorKind, TaskFailureKind.network);
    expect(viewModel.errorMessage, contains('No hay conexión'));
  });

  test(
    'un fallo produce error, tipo y el reintento recupera la lista',
    () async {
      final repository = _FakeTaskRepository([
        () async => throw const TaskFailure(TaskFailureKind.network),
        () async => const [_task],
      ]);
      final viewModel = TasksViewModel(repository);

      await viewModel.loadTasks();

      expect(viewModel.status, TaskListStatus.error);
      expect(viewModel.hasError, isTrue);
      expect(viewModel.errorKind, TaskFailureKind.network);
      expect(viewModel.errorMessage, contains('No hay conexión'));
      expect(viewModel.tasks, isEmpty);

      await viewModel.loadTasks();

      expect(repository.calls, 2);
      expect(viewModel.status, TaskListStatus.success);
      expect(viewModel.errorKind, isNull);
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.tasks, hasLength(1));
    },
  );

  test('distingue un error del servidor de uno de red', () async {
    final repository = _FakeTaskRepository([
      () async => throw const TaskFailure(TaskFailureKind.server),
    ]);
    final viewModel = TasksViewModel(repository);

    await viewModel.loadTasks();

    expect(viewModel.status, TaskListStatus.error);
    expect(viewModel.errorKind, TaskFailureKind.server);
    expect(viewModel.errorMessage, contains('servidor'));
    expect(viewModel.errorMessage, isNot(contains('No hay conexión')));
  });

  test('no duplica la solicitud mientras hay una carga en curso', () async {
    final completer = Completer<List<Task>>();
    final repository = _FakeTaskRepository([() => completer.future]);
    final viewModel = TasksViewModel(repository);

    final first = viewModel.loadTasks();
    final second = viewModel.loadTasks(); // debe ignorarse
    await second;

    expect(repository.calls, 1);

    completer.complete(const [_task]);
    await first;

    expect(viewModel.status, TaskListStatus.success);
    expect(repository.calls, 1);
  });

  test('filtra por título y estado sin alterar la lista original', () async {
    final completed = _task.copyWith(
      title: 'Comprar materiales',
      isCompleted: true,
    );
    final viewModel = TasksViewModel(FakeTaskRepository([_task, completed]));
    await viewModel.loadTasks();

    expect(viewModel.tasks, hasLength(2));
    expect(viewModel.visibleTasks, hasLength(2));

    viewModel.setQuery('EXPOSICIÓN');
    expect(viewModel.visibleTasks.map((task) => task.id), [1]);

    viewModel.setOnlyPending(true);
    expect(viewModel.visibleTasks, hasLength(1));
    expect(viewModel.visibleTasks.single.isCompleted, isFalse);

    viewModel.setQuery('comprar');
    expect(viewModel.visibleTasks, isEmpty);

    viewModel.clearFilters();
    expect(viewModel.query, isEmpty);
    expect(viewModel.onlyPending, isFalse);
    expect(viewModel.visibleTasks, hasLength(2));
    expect(viewModel.tasks, hasLength(2));
  });

  test('crea una tarea a través del Repository', () async {
    final repository = _CrudTaskRepository();
    final viewModel = TasksViewModel(repository);
    await viewModel.loadTasks();

    expect(viewModel.status, TaskListStatus.empty);
    expect(viewModel.nextTaskId, 1);

    final saved = await viewModel.createTask(_task);

    expect(saved, isNull);
    expect(repository.tasks, hasLength(1));
    expect(viewModel.status, TaskListStatus.success);
    expect(viewModel.tasks.first.title, 'Preparar la exposición');
    expect(viewModel.nextTaskId, 2);
    expect(viewModel.errorMessage, isNull);
  });

  test('actualiza y elimina tareas existentes', () async {
    final repository = _CrudTaskRepository([_task]);
    final viewModel = TasksViewModel(repository);
    await viewModel.loadTasks();

    final updated = Task(
      id: _task.id,
      title: 'Preparar la exposición final',
      description: _task.description,
      priority: _task.priority,
      status: _task.status,
      userId: _task.userId,
      dueDate: _task.dueDate,
    );

    expect(await viewModel.updateTask(updated), isNull);
    expect(viewModel.tasks.single.title, 'Preparar la exposición final');

    expect(await viewModel.deleteTask(_task.id), isNull);
    expect(viewModel.tasks, isEmpty);
    expect(viewModel.status, TaskListStatus.empty);
  });

  test('un fallo de escritura conserva la lista y devuelve el fallo', () async {
    final repository = _CrudTaskRepository([_task]);
    final viewModel = TasksViewModel(repository);
    await viewModel.loadTasks();
    repository.failWrites = true;

    final updated = Task(
      id: _task.id,
      title: 'Cambio no guardado',
      description: _task.description,
      priority: _task.priority,
      status: _task.status,
      userId: _task.userId,
      dueDate: _task.dueDate,
    );

    final updateFailure = await viewModel.updateTask(updated);
    expect(updateFailure, isNotNull);
    expect(updateFailure!.kind, TaskFailureKind.network);
    expect(viewModel.tasks.single.title, 'Preparar la exposición');

    final deleteFailure = await viewModel.deleteTask(_task.id);
    expect(deleteFailure, isNotNull);
    expect(deleteFailure!.kind, TaskFailureKind.network);
    expect(viewModel.tasks, hasLength(1));
  });
}
