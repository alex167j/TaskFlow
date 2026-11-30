import 'package:dio/dio.dart';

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
            ),
          );

  final Dio _dio;

  String get _namespace => TaskApiConfig.namespace;

  /// Lista las tareas: primero los paths del espacio de nombres y luego
  /// cada entrada `tasks/{id}`. Devuelve solo modelos; los estados de la
  /// interfaz son responsabilidad del ViewModel.
  Future<List<Task>> fetchTasks() async {
    final response = await _dio.get<Map<String, dynamic>>('/list/$_namespace');

    final entries = response.data?['entries'];
    if (entries is! List) return const [];

    final tasks = <Task>[];
    for (final entry in entries) {
      if (entry is! Map<String, dynamic>) continue;

      final path = entry['path'];
      if (path is! String || !path.startsWith('tasks/')) continue;

      final taskResponse = await _dio.get<Map<String, dynamic>>(
        '/$_namespace/$path',
      );
      final data = taskResponse.data;
      if (data != null) tasks.add(Task.fromJson(data));
    }

    tasks.sort((a, b) => a.id.compareTo(b.id));
    return tasks;
  }

  /// POST /tasks/{id}: crea o reemplaza la entrada de la tarea.
  Future<Task> createTask(Task task) async {
    await _dio.post<void>('/$_namespace/tasks/${task.id}', data: task.toJson());
    return task;
  }

  /// PATCH /tasks/{id}: actualiza solo los campos enviados.
  Future<Task> updateTask(Task task) async {
    await _dio.patch<void>(
      '/$_namespace/tasks/${task.id}',
      data: task.toJson(),
    );
    return task;
  }

  /// DELETE /tasks/{id}: elimina la entrada de la tarea.
  Future<void> deleteTask(int id) async {
    await _dio.delete<void>('/$_namespace/tasks/$id');
  }
}
