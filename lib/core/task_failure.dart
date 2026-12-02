import 'dart:io';

import 'package:dio/dio.dart';

/// Tipos de fallo que la interfaz sabe explicar y diferenciar.
enum TaskFailureKind {
  /// No hay conectividad o el host no responde.
  network,

  /// La solicitud superó el tiempo máximo configurado.
  timeout,

  /// La API respondió con un error 5xx.
  server,

  /// La API rechazó los datos enviados (400/422).
  validation,

  /// El recurso solicitado ya no existe (404).
  notFound,

  /// Cualquier otro error no clasificado.
  unknown,
}

/// Error de dominio de la capa de datos.
///
/// Traduce detalles técnicos (`DioException`, códigos HTTP) a un tipo y un
/// mensaje comprensible en español. Las pantallas nunca ven URL, códigos ni
/// trazas: solo reciben este objeto y deciden qué acción ofrecer.
class TaskFailure implements Exception {
  const TaskFailure(this.kind, {this.statusCode});

  final TaskFailureKind kind;
  final int? statusCode;

  /// Mensaje único, breve y accionable para la persona.
  String get message => switch (kind) {
    TaskFailureKind.network =>
      'No hay conexión. Revisa tu red e intenta de nuevo.',
    TaskFailureKind.timeout =>
      'La operación tardó demasiado. Intenta de nuevo.',
    TaskFailureKind.server =>
      'El servidor no respondió correctamente. Intenta más tarde.',
    TaskFailureKind.validation =>
      'La API rechazó los datos. Revisa la información e intenta de nuevo.',
    TaskFailureKind.notFound => 'La tarea ya no existe. Actualiza el listado.',
    TaskFailureKind.unknown => 'Ocurrió un error inesperado. Intenta de nuevo.',
  };

  /// Clasifica una excepción de dio sin exponer sus detalles a la vista.
  factory TaskFailure.fromDio(DioException error) {
    final status = error.response?.statusCode;

    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout => const TaskFailure(
        TaskFailureKind.timeout,
      ),
      DioExceptionType.connectionError || DioExceptionType.badCertificate =>
        const TaskFailure(TaskFailureKind.network),
      DioExceptionType.badResponse => _fromStatus(status),
      DioExceptionType.cancel => const TaskFailure(TaskFailureKind.unknown),
      DioExceptionType.unknown =>
        error.error is SocketException
            ? const TaskFailure(TaskFailureKind.network)
            : TaskFailure(TaskFailureKind.unknown, statusCode: status),
    };
  }

  static TaskFailure _fromStatus(int? status) {
    if (status == 400 || status == 409 || status == 422) {
      return TaskFailure(TaskFailureKind.validation, statusCode: status);
    }
    if (status == 404) {
      return TaskFailure(TaskFailureKind.notFound, statusCode: status);
    }
    if (status != null && status >= 500) {
      return TaskFailure(TaskFailureKind.server, statusCode: status);
    }
    return TaskFailure(TaskFailureKind.unknown, statusCode: status);
  }

  @override
  String toString() => 'TaskFailure(${kind.name}, statusCode: $statusCode)';
}
