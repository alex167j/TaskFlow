import 'package:dio/dio.dart';

import '../../../core/task_failure.dart';
import '../domain/task.dart';
import 'task_api_service.dart';
import 'task_repository.dart';

/// Implementación remota: usa el [TaskApiService] para las cuatro
/// operaciones del CRUD y traduce los errores de dio a [TaskFailure].
class RemoteTaskRepository implements TaskRepository {
  RemoteTaskRepository(this._apiService);

  final TaskApiService _apiService;

  /// Ejecuta una solicitud y convierte cualquier error de dio en un fallo
  /// tipado. Los detalles técnicos se quedan en esta capa.
  Future<T> _translate<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw TaskFailure.fromDio(error);
    }
  }

  @override
  Future<List<Task>> getTasks() => _translate(_apiService.getTasks);

  @override
  Future<Task> createTask(Task task) =>
      _translate(() => _apiService.createTask(task));

  @override
  Future<Task> updateTask(Task task) =>
      _translate(() => _apiService.updateTask(task));

  @override
  Future<void> deleteTask(int id) =>
      _translate(() => _apiService.deleteTask(id));
}
