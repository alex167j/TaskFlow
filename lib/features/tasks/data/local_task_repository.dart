import '../../../core/task_failure.dart';
import '../domain/task.dart';
import 'task_repository.dart';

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
