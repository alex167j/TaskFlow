import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_theme.dart';
import '../core/settings_screen.dart';
import '../core/user_preferences.dart';
import '../features/tasks/data/remote_task_repository.dart';
import '../features/tasks/data/task_api_service.dart';
import '../features/tasks/data/task_repository.dart';
import '../features/tasks/presentation/task_detail_screen.dart';
import '../features/tasks/presentation/task_form_screen.dart';
import '../features/tasks/presentation/task_list_screen.dart';
import '../features/tasks/presentation/tasks_view_model.dart';

/// Navegación declarativa de TaskFlow:
///   /                → listado de tareas
///   /new             → formulario para registrar una tarea
///   /task/:id/edit   → formulario para editar una tarea por id
///   /task/:id        → detalle de una tarea, identificada por id
///   /settings        → preferencias locales (nombre visible)
/// Cada instancia de la app crea su propio router para no compartir
/// estado de navegación entre ejecuciones (importante en pruebas).
GoRouter crearRouterDeApp() {
  return GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const TaskListScreen()),
      GoRoute(
        path: '/new',
        builder: (context, state) => const TaskFormScreen(),
      ),
      GoRoute(
        path: '/task/:id/edit',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? -1;
          final task = context.read<TasksViewModel>().taskById(id);
          if (task == null) {
            return const _TaskNotFoundScreen();
          }
          return TaskFormScreen(initialTask: task);
        },
      ),
      GoRoute(
        path: '/task/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? -1;
          return TaskDetailScreen(taskId: id);
        },
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => SettingsScreen(
          preferences: UserPreferences(SharedPreferencesAsync()),
        ),
      ),
    ],
  );
}

/// Pantalla de respaldo para una ruta de edición con id inexistente.
class _TaskNotFoundScreen extends StatelessWidget {
  const _TaskNotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tarea no encontrada'),
        centerTitle: true,
      ),
      body: const Center(
        child: Text('No existe una tarea con ese identificador.'),
      ),
    );
  }
}

/// Raíz de la aplicación: entrega Repository y ViewModel sin crear
/// dependencias globales, y configura el tema y las rutas.
class TaskFlowApp extends StatelessWidget {
  const TaskFlowApp({super.key, this.repository});

  /// Permite inyectar otra fuente de datos (por ejemplo, la local en
  /// pruebas). En ejecución normal se usa la API REST.
  final TaskRepository? repository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<TaskRepository>(
          create: (_) => repository ?? RemoteTaskRepository(TaskApiService()),
        ),
        ChangeNotifierProvider<TasksViewModel>(
          create: (context) =>
              TasksViewModel(context.read<TaskRepository>())..loadTasks(),
        ),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'TaskFlow',
        theme: AppTheme.light,
        // Toda la interfaz y los selectores de fecha en español.
        locale: const Locale('es'),
        supportedLocales: const [Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: crearRouterDeApp(),
      ),
    );
  }
}
