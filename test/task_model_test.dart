import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/features/tasks/domain/task.dart';

void main() {
  test('convierte completed y completa campos ausentes', () {
    final task = Task.fromJson({
      'id': 7,
      'title': 'Preparar demo',
      'completed': true,
      'userId': 1,
    });

    expect(task.id, 7);
    expect(task.isCompleted, isTrue);
    expect(task.priority, TaskPriority.medium); // la API no envía prioridad
    expect(task.description, 'Sin descripción');
  });

  test('fromJson interpreta la respuesta de JSONPlaceholder', () {
    final task = Task.fromJson({
      'userId': 1,
      'id': 1,
      'title': 'delectus aut autem',
      'completed': false,
    });

    expect(task.id, 1);
    expect(task.title, 'delectus aut autem');
    expect(task.description, 'Sin descripción'); // la API no lo envía
    expect(task.priority, TaskPriority.medium); // valor por defecto
    expect(task.status, TaskStatus.pending); // completed: false
    expect(task.userId, 1);
  });

  test('fromJson interpreta el formato completo de la especificación', () {
    final task = Task.fromJson({
      'id': 12,
      'title': 'Entregar informe del taller',
      'description': 'Redactar el informe con los avances de la semana',
      'priority': 'high',
      'status': 'completed',
      'userId': 1,
    });

    expect(task.id, 12);
    expect(task.title, 'Entregar informe del taller');
    expect(
      task.description,
      'Redactar el informe con los avances de la semana',
    );
    expect(task.priority, TaskPriority.high);
    expect(task.status, TaskStatus.completed);
    expect(task.userId, 1);
  });

  test('fromJson tolera campos faltantes sin lanzar excepciones', () {
    final task = Task.fromJson(const {});

    expect(task.id, 0);
    expect(task.title, 'Sin título');
    expect(task.status, TaskStatus.pending);
    expect(task.priority, TaskPriority.medium);
    expect(task.dueDate, isNull);
  });

  test('fromJson lee la fecha límite opcional', () {
    final task = Task.fromJson({
      'id': 20,
      'title': 'Preparar exposición',
      'description': 'Armar las diapositivas',
      'priority': 'high',
      'status': 'pending',
      'userId': 1,
      'dueDate': '2026-12-05',
    });

    expect(task.dueDate, DateTime(2026, 12, 5));
  });

  test('fromJson ignora una fecha inválida', () {
    final task = Task.fromJson({
      'title': 'Sin fecha válida',
      'dueDate': 'pronto',
    });

    expect(task.dueDate, isNull);
  });

  test('toJson conserva el formato que espera la API', () {
    final task = Task(
      id: 7,
      title: 'Preparar exposición',
      description: 'Armar las diapositivas',
      priority: TaskPriority.high,
      status: TaskStatus.completed,
      userId: 1,
      dueDate: DateTime(2026, 12, 5),
    );

    final json = task.toJson();

    expect(json['id'], 7);
    expect(json['priority'], 'high');
    expect(json['status'], 'completed');
    expect(json['dueDate'], '2026-12-05T00:00:00.000');

    final copy = Task.fromJson(json);
    expect(copy.title, task.title);
    expect(copy.dueDate, DateTime(2026, 12, 5));
  });

  test('toJson envía dueDate nulo para poder borrar la fecha', () {
    final task = Task(
      id: 8,
      title: 'Sin fecha',
      description: 'La fecha se puede quitar',
      priority: TaskPriority.low,
      status: TaskStatus.pending,
      userId: 1,
    );

    final json = task.toJson();

    expect(json.containsKey('dueDate'), isTrue);
    expect(json['dueDate'], isNull);
  });

  test('copyWith cambia título y estado sin mutar el original', () {
    const task = Task(
      id: 3,
      title: 'Título original',
      description: 'Descripción',
      priority: TaskPriority.medium,
      status: TaskStatus.pending,
      userId: 1,
    );

    final updated = task.copyWith(
      title: 'Título actualizado',
      isCompleted: true,
    );

    expect(updated.title, 'Título actualizado');
    expect(updated.status, TaskStatus.completed);
    expect(updated.isCompleted, isTrue);
    expect(task.title, 'Título original');
    expect(task.isCompleted, isFalse);

    final cleared = task.copyWith(clearDueDate: true);
    expect(cleared.dueDate, isNull);
  });
}
