/// Configuración de la API de práctica escribible.
///
/// El JSON de `mock/tasks.json` sigue siendo la fuente de las tareas de
/// ejemplo, pero la app necesita un servicio que acepte escrituras. MantleDB
/// permite crear, leer, actualizar y eliminar entradas JSON por HTTP sin
/// registro. El espacio de nombres es público y se puede resembrar con
/// `dart run tool/seed_tasks.dart`.
abstract final class TaskApiConfig {
  static const String baseUrl = 'https://mantledb.sh/v2';
  static const String namespace = 'taskflow-alexgc-2026-7a3c';
}
