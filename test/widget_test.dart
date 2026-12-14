import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/main.dart';
import 'package:taskflow/features/tasks/domain/task.dart';
import 'package:taskflow/core/task_failure.dart';
import 'package:taskflow/features/tasks/data/local_task_repository.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/presentation/widgets/task_card.dart';

void main() {
  testWidgets('El listado muestra el saludo y las tareas pendientes', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(TaskFlowApp(repository: LocalTaskRepository()));
    await tester.pumpAndSettle(); // espera la carga del ViewModel

    expect(find.text('TaskFlow'), findsOneWidget);
    expect(find.text('¡Hola, Estudiante!'), findsOneWidget);
    expect(find.textContaining('tareas pendientes'), findsOneWidget);
    expect(find.text('Entregar informe del taller'), findsOneWidget);
    expect(find.byType(TaskCard), findsWidgets);
  });

  testWidgets('Al tocar una tarjeta se abre la ruta de detalle', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(TaskFlowApp(repository: LocalTaskRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Entregar informe del taller'));
    await tester.pumpAndSettle();

    expect(find.text('Detalle de tarea'), findsOneWidget);
    expect(
      find.text(
        'Redactar el informe del taller de Flutter con los avances de la Semana 1 y entregarlo en el aula virtual.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('El detalle se abre por id de la tarea tocada', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(TaskFlowApp(repository: LocalTaskRepository()));
    await tester.pumpAndSettle();

    // Abre una tarea distinta (id 2) para comprobar el parámetro de ruta.
    await tester.tap(find.text('Repasar layouts de Flutter'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Estudiar Row, Column, Expanded y ListView antes de la sesión práctica con el docente.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('El detalle permite marcar una tarea como completada', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(TaskFlowApp(repository: LocalTaskRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Entregar informe del taller'));
    await tester.pumpAndSettle();

    expect(find.text('Marcar como completada'), findsOneWidget);
    await tester.tap(find.text('Marcar como completada'));
    await tester.pumpAndSettle();

    expect(find.text('Tarea actualizada.'), findsOneWidget);
    expect(find.text('Marcar como pendiente'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Tienes 2 tareas pendientes.'), findsOneWidget);
  });

  testWidgets('Al regresar el listado se conserva completo', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(TaskFlowApp(repository: LocalTaskRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Repasar layouts de Flutter'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('TaskFlow'), findsOneWidget);
    expect(
      find.text(
        'Estudiar Row, Column, Expanded y ListView antes de la sesión práctica con el docente.',
      ),
      findsOneWidget, // la tarjeta sigue en el listado: no se perdió nada
    );
  });

  testWidgets('El error muestra Reintentar y recupera el listado', (
    WidgetTester tester,
  ) async {
    final repository = _FallibleTaskRepository();
    await tester.pumpWidget(TaskFlowApp(repository: repository));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('No se pudieron cargar las tareas'),
      findsOneWidget,
    );
    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.byType(TaskCard), findsNothing);

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(repository.calls, 2);
    expect(find.text('Tarea recuperada'), findsOneWidget);
    expect(find.text('Reintentar'), findsNothing);
  });

  testWidgets('El estado vacío se muestra cuando no hay tareas', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const TaskFlowApp(repository: _EmptyTaskRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Todavía no hay tareas para mostrar.'), findsOneWidget);
    expect(find.text('Actualizar'), findsOneWidget);
    expect(find.byType(TaskCard), findsNothing);
    expect(find.text('Tienes 0 tareas pendientes.'), findsOneWidget);
  });

  testWidgets('La barra superior ofrece actualizar manualmente', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(TaskFlowApp(repository: LocalTaskRepository()));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Actualizar tareas'), findsOneWidget);
  });

  testWidgets('El botón flotante abre el formulario de nueva tarea', (
    WidgetTester tester,
  ) async {
    await _abrirFormulario(tester);

    expect(find.text('Nueva tarea'), findsOneWidget);
    expect(find.text('Título *'), findsOneWidget);
    expect(find.text('Prioridad *'), findsOneWidget);
    expect(find.text('Guardar'), findsOneWidget);
  });

  testWidgets('El formulario valida y agrega la tarea al listado', (
    WidgetTester tester,
  ) async {
    await _abrirFormulario(tester);

    await tester.ensureVisible(find.text('Guardar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Escribe un título.'), findsOneWidget);
    expect(find.text('Selecciona una prioridad.'), findsOneWidget);
    expect(find.text('Nueva tarea'), findsOneWidget); // sigue en el formulario

    await tester.enterText(
      find.byKey(const Key('task-title-field')),
      'Preparar la exposición',
    );
    await tester.tap(find.byKey(const Key('priority-high')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Guardar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Nueva tarea'), findsNothing);
    expect(find.text('Tienes 4 tareas pendientes.'), findsOneWidget);
    expect(find.text('Tarea creada.'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Preparar la exposición'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Preparar la exposición'), findsOneWidget);
  });

  testWidgets('El formulario exige al menos tres caracteres en el título', (
    WidgetTester tester,
  ) async {
    await _abrirFormulario(tester);

    await tester.enterText(find.byKey(const Key('task-title-field')), 'Ok');
    await tester.tap(find.byKey(const Key('priority-high')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Guardar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Usa al menos 3 caracteres.'), findsOneWidget);
    expect(find.text('Nueva tarea'), findsOneWidget);
  });

  testWidgets('La fecha límite es opcional y se puede quitar', (
    WidgetTester tester,
  ) async {
    await _abrirFormulario(tester);

    expect(find.text('Sin fecha'), findsOneWidget);

    await tester.ensureVisible(find.text('Sin fecha'));
    await tester.tap(find.text('Sin fecha'));
    await tester.pumpAndSettle();

    expect(find.text('Selecciona la fecha límite'), findsOneWidget);
    await tester.tap(find.text('Aceptar'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Quitar fecha'), findsOneWidget);
    expect(find.text('Sin fecha'), findsNothing);

    await tester.tap(find.byTooltip('Quitar fecha'));
    await tester.pumpAndSettle();

    expect(find.text('Sin fecha'), findsOneWidget);
    expect(find.byTooltip('Quitar fecha'), findsNothing);
  });

  testWidgets('El detalle permite editar y el listado refleja el cambio', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(TaskFlowApp(repository: LocalTaskRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Entregar informe del taller'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('edit-task-button')));
    await tester.tap(find.byKey(const Key('edit-task-button')));
    await tester.pumpAndSettle();

    expect(find.text('Editar tarea'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('task-title-field')),
      'Informe corregido',
    );
    await tester.ensureVisible(find.byKey(const Key('status-completed')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('status-completed')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('save-task-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-task-button')));
    await tester.pumpAndSettle();

    expect(find.text('Detalle de tarea'), findsOneWidget);
    expect(find.text('Informe corregido'), findsOneWidget);
    expect(find.text('Completada'), findsOneWidget);
    expect(find.text('Tarea actualizada.'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('Informe corregido'), findsOneWidget);
    expect(find.text('Entregar informe del taller'), findsNothing);
    expect(find.text('Tienes 2 tareas pendientes.'), findsOneWidget);
  });

  testWidgets('Eliminar pide confirmación y actualiza el listado', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(TaskFlowApp(repository: LocalTaskRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Entregar informe del taller'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('delete-task-button')));
    await tester.tap(find.byKey(const Key('delete-task-button')));
    await tester.pumpAndSettle();

    expect(find.text('Eliminar tarea'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Detalle de tarea'), findsOneWidget);

    await tester.tap(find.byKey(const Key('delete-task-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-delete-button')));
    await tester.pumpAndSettle();

    expect(find.text('TaskFlow'), findsOneWidget);
    expect(find.text('Tarea eliminada.'), findsOneWidget);
    expect(find.text('Entregar informe del taller'), findsNothing);
    expect(find.text('Tienes 2 tareas pendientes.'), findsOneWidget);
  });

  testWidgets('Si falla el alta, el formulario conserva los datos', (
    WidgetTester tester,
  ) async {
    await _abrirFormulario(
      tester,
      repository: const _WriteFailTaskRepository(),
    );

    await tester.enterText(
      find.byKey(const Key('task-title-field')),
      'Tarea sin red',
    );
    await tester.tap(find.byKey(const Key('priority-medium')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('save-task-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-task-button')));
    await tester.pumpAndSettle();

    expect(find.text('Nueva tarea'), findsOneWidget);
    expect(find.text('Tarea sin red'), findsOneWidget);
    expect(find.textContaining('No se pudo guardar la tarea'), findsOneWidget);
    expect(find.textContaining('No hay conexión'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('Si falla la eliminación, informa y permite reintentar', (
    WidgetTester tester,
  ) async {
    final repository = _DeleteFailTaskRepository();
    await tester.pumpWidget(TaskFlowApp(repository: repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tarea con borrado fallido'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('delete-task-button')));
    await tester.tap(find.byKey(const Key('delete-task-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-delete-button')));
    await tester.pumpAndSettle();

    expect(find.text('Detalle de tarea'), findsOneWidget);
    expect(find.textContaining('No se pudo eliminar la tarea'), findsOneWidget);
    expect(find.textContaining('servidor'), findsOneWidget);
    expect(repository.deleteCalls, 1);

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(repository.deleteCalls, 2);
    expect(find.text('Detalle de tarea'), findsOneWidget);
  });
}

/// Abre el formulario desde el listado con la fuente de datos indicada.
Future<void> _abrirFormulario(
  WidgetTester tester, {
  TaskRepository? repository,
}) async {
  await tester.pumpWidget(
    TaskFlowApp(repository: repository ?? LocalTaskRepository()),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.byTooltip('Nueva tarea'));
  await tester.pumpAndSettle();
}

/// Falla la primera consulta y responde bien en el reintento.
class _FallibleTaskRepository implements TaskRepository {
  int calls = 0;

  @override
  Future<List<Task>> getTasks() async {
    calls++;
    if (calls == 1) {
      throw const TaskFailure(TaskFailureKind.network);
    }
    return const [
      Task(
        id: 10,
        title: 'Tarea recuperada',
        description: 'La segunda consulta respondió correctamente.',
        priority: TaskPriority.medium,
        status: TaskStatus.pending,
        userId: 1,
      ),
    ];
  }

  @override
  Future<Task> createTask(Task task) async => task;

  @override
  Future<Task> updateTask(Task task) async => task;

  @override
  Future<void> deleteTask(int id) async {}
}

/// Consulta correcta sin tareas: permite comprobar el estado vacío.
class _EmptyTaskRepository implements TaskRepository {
  const _EmptyTaskRepository();

  @override
  Future<List<Task>> getTasks() async => const [];

  @override
  Future<Task> createTask(Task task) async => task;

  @override
  Future<Task> updateTask(Task task) async => task;

  @override
  Future<void> deleteTask(int id) async {}
}

/// Simula que la API rechaza cualquier escritura.
class _WriteFailTaskRepository implements TaskRepository {
  const _WriteFailTaskRepository();

  @override
  Future<List<Task>> getTasks() async => const [];

  @override
  Future<Task> createTask(Task task) async {
    throw const TaskFailure(TaskFailureKind.network);
  }

  @override
  Future<Task> updateTask(Task task) async {
    throw const TaskFailure(TaskFailureKind.network);
  }

  @override
  Future<void> deleteTask(int id) async {
    throw const TaskFailure(TaskFailureKind.network);
  }
}

/// Listado correcto, pero la API rechaza cualquier eliminación.
class _DeleteFailTaskRepository implements TaskRepository {
  int deleteCalls = 0;

  @override
  Future<List<Task>> getTasks() async => const [
    Task(
      id: 1,
      title: 'Tarea con borrado fallido',
      description: 'La API responde con un error al eliminar.',
      priority: TaskPriority.medium,
      status: TaskStatus.pending,
      userId: 1,
    ),
  ];

  @override
  Future<Task> createTask(Task task) async => task;

  @override
  Future<Task> updateTask(Task task) async => task;

  @override
  Future<void> deleteTask(int id) async {
    deleteCalls++;
    throw const TaskFailure(TaskFailureKind.server, statusCode: 500);
  }
}
