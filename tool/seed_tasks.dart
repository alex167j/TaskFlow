import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:taskflow/features/tasks/data/api_config.dart';

/// Vuelve a sembrar la API de práctica con las tareas de `mock/tasks.json`.
///
/// Uso, desde la raíz del proyecto:
///   dart run tool/seed_tasks.dart
///
/// Elimina las entradas `tasks/*` existentes y crea una por cada tarea del
/// archivo. No toca otras entradas del espacio de nombres.
Future<void> main() async {
  final seedFile = File('mock/tasks.json');
  if (!seedFile.existsSync()) {
    stderr.writeln(
      'No se encontró mock/tasks.json. Ejecuta el script desde la raíz del proyecto.',
    );
    exitCode = 1;
    return;
  }

  final decoded = jsonDecode(await seedFile.readAsString());
  if (decoded is! List) {
    stderr.writeln('mock/tasks.json debe contener un arreglo de tareas.');
    exitCode = 1;
    return;
  }

  final dio = Dio(
    BaseOptions(
      baseUrl: TaskApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  final listing = await dio.get<Map<String, dynamic>>(
    '/list/${TaskApiConfig.namespace}',
    // Un espacio de nombres nuevo responde 404 hasta la primera escritura.
    options: Options(
      validateStatus: (status) => status != null && status < 500,
    ),
  );
  final entries = listing.data?['entries'];

  var deleted = 0;
  if (entries is List) {
    for (final entry in entries) {
      if (entry is! Map<String, dynamic>) continue;
      final path = entry['path'];
      if (path is! String || !path.startsWith('tasks/')) continue;

      await dio.delete<void>('/${TaskApiConfig.namespace}/$path');
      deleted++;
    }
  }

  var created = 0;
  for (final item in decoded) {
    if (item is! Map<String, dynamic>) continue;
    final id = item['id'];
    if (id is! num) continue;

    await dio.post<void>('/${TaskApiConfig.namespace}/tasks/$id', data: item);
    created++;
  }

  stdout.writeln(
    'Listo: $deleted entradas eliminadas y $created tareas sembradas '
    'en "${TaskApiConfig.namespace}".',
  );
}
