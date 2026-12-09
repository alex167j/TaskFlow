import 'package:flutter/foundation.dart';

import '../../../core/task_failure.dart';
import '../data/task_repository.dart';
import '../domain/task.dart';

/// Estados posibles del listado de tareas. La vista los representa uno a
/// uno, de modo que nunca tiene que deducir qué mostrar combinando
/// banderas (`isLoading`, `tasks.isEmpty`, `errorMessage`, etc.).
enum TaskListStatus {
  /// Antes de la primera consulta (mientras la app arranca).
  initial,

  /// Consulta en curso: la pantalla muestra el indicador de carga.
  loading,

  /// Consulta correcta con al menos una tarea.
  success,

  /// Consulta correcta sin tareas: estado vacío.
  empty,

  /// La consulta falló: mensaje de error y opción de reintentar.
  error,
}

/// Convierte los datos del Repository en estado de interfaz.
/// No dibuja widgets: la vista decide cómo mostrar carga, lista,
/// vacío o error.
class TasksViewModel extends ChangeNotifier {
  TasksViewModel(this._repository);

  final TaskRepository _repository;

  TaskListStatus _status = TaskListStatus.initial;
  List<Task> _tasks = const [];
  TaskFailureKind? _errorKind;
  String? _errorMessage;

  /// Texto de búsqueda y filtro de estado (sesión 14). Solo cambian qué
  /// tareas se muestran; la lista original permanece intacta.
  String query = '';
  bool onlyPending = false;

  TaskListStatus get status => _status;

  bool get isLoading => _status == TaskListStatus.loading;

  List<Task> get tasks => List.unmodifiable(_tasks);

  /// Lista derivada: aplica la búsqueda por título (sin distinguir
  /// mayúsculas) y el filtro de pendientes sobre [tasks].
  List<Task> get visibleTasks => tasks.where((task) {
    final matchesText = task.title.toLowerCase().contains(
      query.trim().toLowerCase(),
    );
    final matchesState = !onlyPending || !task.isCompleted;
    return matchesText && matchesState;
  }).toList();

  TaskFailureKind? get errorKind => _errorKind;

  String? get errorMessage => _errorMessage;

  bool get hasError => _status == TaskListStatus.error;

  /// La consulta terminó correctamente y no hay tareas.
  bool get isEmpty => _status == TaskListStatus.empty;

  int get pendingCount => _tasks.where((task) => !task.isCompleted).length;

  /// Siguiente id disponible para una tarea nueva. La API de práctica no
  /// genera ids: la app los calcula a partir de la lista actual.
  int get nextTaskId =>
      _tasks.fold<int>(0, (maxId, task) => task.id > maxId ? task.id : maxId) +
      1;

  /// Crea una tarea en el Repository y la agrega al listado.
  /// Devuelve `null` si funcionó o el [TaskFailure] si falló, para que la
  /// vista explique el problema y ofrezca reintentar sin perder los datos
  /// del formulario.
  Future<TaskFailure?> createTask(Task task) async {
    try {
      final created = await _repository.createTask(task);
      _tasks = [..._tasks, created];
      _status = TaskListStatus.success;
      _errorKind = null;
      _errorMessage = null;
      notifyListeners();
      return null;
    } catch (error) {
      return _failureFrom(error);
    }
  }

  /// Actualiza una tarea existente y refleja los cambios en el listado.
  /// Devuelve `null` si funcionó o el [TaskFailure] correspondiente.
  Future<TaskFailure?> updateTask(Task task) async {
    try {
      final updated = await _repository.updateTask(task);
      _tasks = [
        for (final item in _tasks) item.id == updated.id ? updated : item,
      ];
      notifyListeners();
      return null;
    } catch (error) {
      return _failureFrom(error);
    }
  }

  /// Elimina una tarea y ajusta el estado del listado.
  /// Devuelve `null` si funcionó o el [TaskFailure] correspondiente.
  Future<TaskFailure?> deleteTask(int id) async {
    try {
      await _repository.deleteTask(id);
      _tasks = [
        for (final task in _tasks)
          if (task.id != id) task,
      ];
      _status = _tasks.isEmpty ? TaskListStatus.empty : TaskListStatus.success;
      notifyListeners();
      return null;
    } catch (error) {
      return _failureFrom(error);
    }
  }

  /// Alterna entre pendiente y completada (sesión 6). Reutiliza la
  /// actualización remota para que el listado y el detalle coincidan.
  Future<TaskFailure?> toggleCompleted(int id) async {
    final current = taskById(id);
    if (current == null) {
      return const TaskFailure(TaskFailureKind.notFound);
    }
    return updateTask(current.copyWith(isCompleted: !current.isCompleted));
  }

  /// Normaliza cualquier excepción del Repository a un fallo tipado.
  TaskFailure _failureFrom(Object error) =>
      error is TaskFailure ? error : const TaskFailure(TaskFailureKind.unknown);

  Task? taskById(int id) {
    final matches = _tasks.where((task) => task.id == id);
    return matches.isEmpty ? null : matches.first;
  }

  /// Búsqueda por id opcional, compatible con la ruta `/task/:id`.
  Task? findTask(int? id) => id == null ? null : taskById(id);

  /// Aplica el texto de búsqueda y avisa a la vista sin consultar la API.
  void setQuery(String value) {
    query = value;
    notifyListeners();
  }

  /// Activa o desactiva el filtro «Solo pendientes».
  void setOnlyPending(bool value) {
    onlyPending = value;
    notifyListeners();
  }

  /// Recupera la lista completa ya cargada.
  void clearFilters() {
    query = '';
    onlyPending = false;
    notifyListeners();
  }

  /// Carga las tareas desde el Repository y publica cada transición:
  /// carga → éxito, vacío o error. También es la acción de **Reintentar**
  /// y de la actualización manual.
  Future<void> loadTasks() async {
    if (isLoading) return; // evita solicitudes duplicadas

    _status = TaskListStatus.loading;
    _errorKind = null;
    _errorMessage = null;
    notifyListeners();

    try {
      final tasks = await _repository.getTasks();
      _tasks = tasks;
      _status = tasks.isEmpty ? TaskListStatus.empty : TaskListStatus.success;
    } catch (error) {
      // La vista recibe un mensaje comprensible, no URL, códigos HTTP ni
      // trazas; además conserva el tipo para elegir icono y acción.
      final failure = _failureFrom(error);
      _errorKind = failure.kind;
      _errorMessage = 'No se pudieron cargar las tareas. ${failure.message}';
      _status = TaskListStatus.error;
    }

    notifyListeners();
  }
}
