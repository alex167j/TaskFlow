import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/features/tasks/data/api_config.dart';
import 'package:taskflow/features/tasks/data/task.dart';
import 'package:taskflow/features/tasks/data/task_api_service.dart';
import 'package:taskflow/core/task_failure.dart';

const _taskJson = <String, dynamic>{
  'id': 1,
  'title': 'Preparar exposición',
  'description': 'Armar las diapositivas',
  'priority': 'high',
  'status': 'pending',
  'userId': 1,
  'dueDate': null,
};

/// Responde sin red y registra cada solicitud para comprobar el verbo,
/// la ruta y el cuerpo enviados.
class _FakeMantleDbInterceptor extends Interceptor {
  final List<RequestOptions> requests = [];

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    requests.add(options);

    if (options.path == '/list/${TaskApiConfig.namespace}') {
      handler.resolve(
        Response<Map<String, dynamic>>(
          requestOptions: options,
          statusCode: 200,
          data: {
            'namespace': TaskApiConfig.namespace,
            'entries': [
              {'path': 'tasks/1'},
              {'path': 'config'},
            ],
          },
        ),
      );
      return;
    }

    if (options.method == 'GET') {
      handler.resolve(
        Response<Map<String, dynamic>>(
          requestOptions: options,
          statusCode: 200,
          data: _taskJson,
        ),
      );
      return;
    }

    handler.resolve(
      Response<Map<String, dynamic>>(
        requestOptions: options,
        statusCode: 200,
        data: {'success': true},
      ),
    );
  }
}

void main() {
  test('fetchTasks lee las entradas tasks/ y descarta otras rutas', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'));
    final interceptor = _FakeMantleDbInterceptor();
    dio.interceptors.add(interceptor);
    final service = TaskApiService(dio: dio);

    final tasks = await service.fetchTasks();

    expect(tasks, hasLength(1));
    expect(tasks.single.title, 'Preparar exposición');
    expect(interceptor.requests, hasLength(2)); // listado + una tarea
    expect(interceptor.requests.first.path, '/list/${TaskApiConfig.namespace}');
    expect(
      interceptor.requests.last.path,
      '/${TaskApiConfig.namespace}/tasks/1',
    );
  });

  test('create, update y delete usan POST, PATCH y DELETE', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'));
    final interceptor = _FakeMantleDbInterceptor();
    dio.interceptors.add(interceptor);
    final service = TaskApiService(dio: dio);
    final task = Task.fromJson(_taskJson);

    await service.createTask(task);
    await service.updateTask(task);
    await service.deleteTask(task.id);

    expect(interceptor.requests.map((request) => request.method).toList(), [
      'POST',
      'PATCH',
      'DELETE',
    ]);
    expect(
      interceptor.requests.first.path,
      '/${TaskApiConfig.namespace}/tasks/1',
    );
    expect(interceptor.requests.first.data, task.toJson());
    expect(interceptor.requests[1].data, task.toJson());
  });

  test('un espacio de nombres vacío produce una lista vacía', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.reject(
            DioException(
              requestOptions: options,
              type: DioExceptionType.badResponse,
              response: Response<dynamic>(
                requestOptions: options,
                statusCode: 404,
              ),
            ),
          );
        },
      ),
    );
    final service = TaskApiService(dio: dio);

    expect(await service.fetchTasks(), isEmpty);
  });

  test('traduce un 503 a TaskFailure de servidor', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.reject(
            DioException(
              requestOptions: options,
              type: DioExceptionType.badResponse,
              response: Response<dynamic>(
                requestOptions: options,
                statusCode: 503,
              ),
            ),
          );
        },
      ),
    );
    final service = TaskApiService(dio: dio);

    await expectLater(
      service.fetchTasks(),
      throwsA(
        isA<TaskFailure>()
            .having((failure) => failure.kind, 'kind', TaskFailureKind.server)
            .having((failure) => failure.statusCode, 'statusCode', 503),
      ),
    );
  });

  test('traduce la falta de conexión a TaskFailure de red', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.reject(
            DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
            ),
          );
        },
      ),
    );
    final service = TaskApiService(dio: dio);

    await expectLater(
      service.createTask(Task.fromJson(_taskJson)),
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
