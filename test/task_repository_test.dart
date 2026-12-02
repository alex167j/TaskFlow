import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/core/task_failure.dart';
import 'package:taskflow/features/tasks/data/local_task_repository.dart';
import 'package:taskflow/features/tasks/data/remote_task_repository.dart';
import 'package:taskflow/features/tasks/data/task_api_service.dart';
import 'package:taskflow/features/tasks/domain/task.dart';

RemoteTaskRepository _repositoryThatFails(
  DioExceptionType type, {
  int? status,
}) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        handler.reject(
          DioException(
            requestOptions: options,
            type: type,
            response: status == null
                ? null
                : Response<dynamic>(
                    requestOptions: options,
                    statusCode: status,
                  ),
          ),
        );
      },
    ),
  );
  return RemoteTaskRepository(TaskApiService(dio: dio));
}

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

  test(
    'RemoteTaskRepository traduce un 503 a TaskFailure de servidor',
    () async {
      final repository = _repositoryThatFails(
        DioExceptionType.badResponse,
        status: 503,
      );

      await expectLater(
        repository.getTasks(),
        throwsA(
          isA<TaskFailure>()
              .having((failure) => failure.kind, 'kind', TaskFailureKind.server)
              .having((failure) => failure.statusCode, 'statusCode', 503),
        ),
      );
    },
  );

  test('RemoteTaskRepository traduce la falta de conexión a red', () async {
    final repository = _repositoryThatFails(DioExceptionType.connectionError);

    await expectLater(
      repository.getTasks(),
      throwsA(
        isA<TaskFailure>().having(
          (failure) => failure.kind,
          'kind',
          TaskFailureKind.network,
        ),
      ),
    );
  });
}
