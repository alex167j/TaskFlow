import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/core/task_failure.dart';

DioException _dioError(
  DioExceptionType type, {
  int? statusCode,
  Object? error,
}) {
  final options = RequestOptions(path: '/tasks');
  return DioException(
    requestOptions: options,
    type: type,
    error: error,
    response: statusCode == null
        ? null
        : Response<dynamic>(requestOptions: options, statusCode: statusCode),
  );
}

void main() {
  test('clasifica timeouts', () {
    for (final type in [
      DioExceptionType.connectionTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
    ]) {
      expect(
        TaskFailure.fromDio(_dioError(type)).kind,
        TaskFailureKind.timeout,
      );
    }
  });

  test('clasifica la falta de conexión', () {
    expect(
      TaskFailure.fromDio(_dioError(DioExceptionType.connectionError)).kind,
      TaskFailureKind.network,
    );
    expect(
      TaskFailure.fromDio(
        _dioError(
          DioExceptionType.unknown,
          error: const SocketException('sin red'),
        ),
      ).kind,
      TaskFailureKind.network,
    );
  });

  test('clasifica los códigos HTTP de la API', () {
    expect(
      TaskFailure.fromDio(
        _dioError(DioExceptionType.badResponse, statusCode: 400),
      ).kind,
      TaskFailureKind.validation,
    );
    expect(
      TaskFailure.fromDio(
        _dioError(DioExceptionType.badResponse, statusCode: 422),
      ).kind,
      TaskFailureKind.validation,
    );
    expect(
      TaskFailure.fromDio(
        _dioError(DioExceptionType.badResponse, statusCode: 404),
      ).kind,
      TaskFailureKind.notFound,
    );
    expect(
      TaskFailure.fromDio(
        _dioError(DioExceptionType.badResponse, statusCode: 500),
      ).kind,
      TaskFailureKind.server,
    );
  });

  test('un error desconocido no se confunde con la red', () {
    final failure = TaskFailure.fromDio(
      _dioError(DioExceptionType.unknown, error: StateError('otro')),
    );

    expect(failure.kind, TaskFailureKind.unknown);
    expect(failure.kind, isNot(TaskFailureKind.network));
  });

  test('cada tipo de fallo tiene un mensaje propio y comprensible', () {
    final messages = <String>{};

    for (final kind in TaskFailureKind.values) {
      final failure = TaskFailure(kind);
      expect(failure.message, isNotEmpty);
      expect(failure.message.endsWith('.'), isTrue);
      messages.add(failure.message);
    }

    expect(messages, hasLength(TaskFailureKind.values.length));
    expect(
      const TaskFailure(TaskFailureKind.network).message,
      contains('conexión'),
    );
    expect(
      const TaskFailure(TaskFailureKind.server).message,
      contains('servidor'),
    );
    expect(
      const TaskFailure(TaskFailureKind.validation).message,
      contains('datos'),
    );
    expect(
      const TaskFailure(TaskFailureKind.timeout).message,
      contains('tardó'),
    );
    expect(
      const TaskFailure(TaskFailureKind.notFound).message,
      contains('ya no existe'),
    );
  });
}
