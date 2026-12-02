import '../domain/task.dart';

/// Contrato de acceso a datos de tareas.
///
/// La interfaz es la única que conoce el ViewModel: así se puede cambiar
/// entre una fuente local y una API REST sin tocar la interfaz de usuario.
/// Cada operación devuelve datos o lanza una excepción; los errores se
/// expresan como [TaskFailure] cuando la implementación los traduce.
abstract class TaskRepository {
  /// Devuelve todas las tareas disponibles.
  Future<List<Task>> getTasks();

  /// Crea una tarea y devuelve la versión guardada.
  Future<Task> createTask(Task task);

  /// Actualiza una tarea existente y devuelve la versión guardada.
  Future<Task> updateTask(Task task);

  /// Elimina la tarea indicada.
  Future<void> deleteTask(int id);
}
