import '../../../core/task_failure.dart';
import 'task.dart';
import 'task_api_service.dart';

/// Contrato de acceso a datos de tareas.
///
/// La interfaz es la única que conoce el ViewModel: así se puede cambiar
/// entre una fuente local y una API REST sin tocar la interfaz de usuario.
/// Cada operación devuelve datos o lanza una excepción; los errores de red
/// se expresan como [TaskFailure]. Interpretar ambos casos como estados de
/// pantalla corresponde al ViewModel.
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

/// Implementación real: usa el TaskApiService para las cuatro
/// operaciones del CRUD y entrega modelos listos para la app.
class TaskApiRepository implements TaskRepository {
  TaskApiRepository(this._apiService);

  final TaskApiService _apiService;

  @override
  Future<List<Task>> getTasks() => _apiService.fetchTasks();

  @override
  Future<Task> createTask(Task task) => _apiService.createTask(task);

  @override
  Future<Task> updateTask(Task task) => _apiService.updateTask(task);

  @override
  Future<void> deleteTask(int id) => _apiService.deleteTask(id);
}

/// Implementación local de respaldo: datos de prueba de las sesiones 3 y 4.
/// Se usa en pruebas automatizadas y como fuente temporal sin red. Mantiene
/// las tareas en memoria para poder probar el CRUD completo.
class LocalTaskRepository implements TaskRepository {
  LocalTaskRepository();

  final List<Task> _tasks = [..._seedTasks];

  static const List<Task> _seedTasks = [
    Task(
      id: 1,
      title: 'Entregar informe del taller',
      description: 'Redactar el informe del taller de Flutter con los avances de la Semana 1 y entregarlo en el aula virtual.',
      priority: TaskPriority.high,
      status: TaskStatus.pending,
      userId: 1,
    ),
    Task(
      id: 2,
      title: 'Repasar layouts de Flutter',
      description: 'Estudiar Row, Column, Expanded y ListView antes de la sesión práctica con el docente.',
      priority: TaskPriority.medium,
      status: TaskStatus.pending,
      userId: 1,
    ),
    Task(
      id: 3,
      title: 'Resolver tabla CRUD',
      description: 'Investigar cómo quedaría el ciclo crear, editar y eliminar de una API de tareas de práctica.',
      priority: TaskPriority.high,
      status: TaskStatus.pending,
      userId: 1,
    ),
    Task(
      id: 4,
      title: 'Practicar tarjetas en inglés',
      description: 'Repasar el vocabulario del nivel intermedio con 10 palabras nuevas por día.',
      priority: TaskPriority.low,
      status: TaskStatus.completed,
      userId: 1,
    ),
    Task(
      id: 5,
      title: 'Preparar quiz de inglés',
      description: 'Completar los ejercicios del módulo 3 y enviar el audio de pronunciación antes del viernes.',
      priority: TaskPriority.medium,
      status: TaskStatus.completed,
      userId: 1,
    ),
  ];

  @override
  Future<List<Task>> getTasks() async => List.unmodifiable(_tasks);

  @override
  Future<Task> createTask(Task task) async {
    _tasks.add(task);
    return task;
  }

  @override
  Future<Task> updateTask(Task task) async {
    final index = _tasks.indexWhere((item) => item.id == task.id);
    if (index == -1) {
      throw const TaskFailure(TaskFailureKind.notFound);
    }
    _tasks[index] = task;
    return task;
  }

  @override
  Future<void> deleteTask(int id) async {
    final index = _tasks.indexWhere((task) => task.id == id);
    if (index == -1) {
      throw const TaskFailure(TaskFailureKind.notFound);
    }
    _tasks.removeAt(index);
  }
}
