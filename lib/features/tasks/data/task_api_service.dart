import 'package:dio/dio.dart';

import '../../../core/task_failure.dart';
import 'api_config.dart';
import 'task.dart';

/// Aísla los detalles técnicos de la red: URL base, métodos HTTP,
/// timeouts y conversión de la respuesta a modelos [Task].
///
/// La API de práctica (MantleDB) guarda una entrada JSON por tarea en
/// `tasks/{id}`. Así se aplican los cuatro verbos del CRUD: GET para
/// consultar, POST para crear, PATCH para actualizar y DELETE para borrar.
class TaskApiService {
  TaskApiService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: TaskApiConfig.baseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
              sendTimeout: const Duration(seconds: 10),
            ),
          );

  final Dio _dio;

  String get _namespace => TaskApiConfig.namespace;

  /// Ejecuta una solicitud y convierte cualquier error de dio en un
  /// [TaskFailure] tipado. Los detalles técnicos se quedan en esta capa.
  Future<T> _request<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw TaskFailure.fromDio(error);
    }
  }

  /// Lista las tareas: primero los paths del espacio de nombres y luego
  /// cada entrada `tasks/{id}`. Devuelve solo modelos; los estados de la
  /// interfaz son responsabilidad del ViewModel.
  Future<List<Task>> fetchTasks() => _request(() async {
    final Response<Map<String, dynamic>> response;
    try {
      response = await _dio.get<Map<String, dynamic>>('/list/$_namespace');
    } on DioException catch (error) {
      // Un espacio de nombres nuevo o vacío responde 404: no es un fallo
      // para la persona, simplemente todavía no hay tareas.
      if (error.response?.statusCode == 404) return const [];
      rethrow;
    }

    final entries = response.data?['entries'];
    if (entries is! List) return const [];

    final tasks = <Task>[];
    for (final entry in entries) {
      if (entry is! Map<String, dynamic>) continue;

      final path = entry['path'];
      if (path is! String || !path.startsWith('tasks/')) continue;

      try {
        final taskResponse = await _dio.get<Map<String, dynamic>>(
          '/$_namespace/$path',
        );
        final data = taskResponse.data;
        if (data != null) tasks.add(Task.fromJson(data));
      } on DioException catch (error) {
        // Si otra persona eliminó la tarea entre el listado y la lectura,
        // se omite en lugar de romper todo el listado.
        if (error.response?.statusCode == 404) continue;
        rethrow;
      }
    }

    tasks.sort((a, b) => a.id.compareTo(b.id));
    return tasks;
  });

  /// POST /tasks/{id}: crea o reemplaza la entrada de la tarea.
  Future<Task> createTask(Task task) => _request(() async {
    await _dio.post<void>('/$_namespace/tasks/${task.id}', data: task.toJson());
    return task;
  });

  /// PATCH /tasks/{id}: actualiza solo los campos enviados.
  Future<Task> updateTask(Task task) => _request(() async {
    await _dio.patch<void>(
      '/$_namespace/tasks/${task.id}',
      data: task.toJson(),
    );
    return task;
  });

  /// DELETE /tasks/{id}: elimina la entrada de la tarea.
  Future<void> deleteTask(int id) => _request(() async {
    await _dio.delete<void>('/$_namespace/tasks/$id');
  });
}
