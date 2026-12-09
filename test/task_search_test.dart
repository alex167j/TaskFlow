import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/features/tasks/data/local_task_repository.dart';
import 'package:taskflow/main.dart';

/// Monta el listado con una ventana alta para que todas las tarjetas de
/// prueba estén construidas y se puedan buscar por texto.
Future<void> _abrirListado(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(TaskFlowApp(repository: LocalTaskRepository()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('busca por título sin distinguir mayúsculas', (tester) async {
    await _abrirListado(tester);

    await tester.enterText(find.byType(TextField), 'INFORME');
    await tester.pumpAndSettle();

    expect(find.text('Entregar informe del taller'), findsOneWidget);
    expect(find.text('Repasar layouts de Flutter'), findsNothing);
  });

  testWidgets('el filtro Solo pendientes oculta las completadas', (
    tester,
  ) async {
    await _abrirListado(tester);
    expect(find.text('Practicar tarjetas en inglés'), findsOneWidget);

    await tester.tap(find.text('Solo pendientes'));
    await tester.pumpAndSettle();

    expect(find.text('Practicar tarjetas en inglés'), findsNothing);
    expect(find.text('Entregar informe del taller'), findsOneWidget);
  });

  testWidgets('muestra sin resultados y Limpiar recupera la lista', (
    tester,
  ) async {
    await _abrirListado(tester);

    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text('No hay resultados para estos filtros.'), findsOneWidget);

    await tester.tap(find.text('Limpiar filtros'));
    await tester.pumpAndSettle();

    expect(find.text('No hay resultados para estos filtros.'), findsNothing);
    expect(find.text('Entregar informe del taller'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, isEmpty);
  });
}
