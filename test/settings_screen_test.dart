import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:taskflow/core/settings_screen.dart';
import 'package:taskflow/core/user_preferences.dart';
import 'package:taskflow/features/tasks/data/local_task_repository.dart';
import 'package:taskflow/main.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('muestra el nombre inicial y guarda el nuevo', (tester) async {
    final preferences = UserPreferences(SharedPreferencesAsync());

    await tester.pumpWidget(
      MaterialApp(home: SettingsScreen(preferences: preferences)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Estudiante'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '  Alex GC  ');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Nombre guardado'), findsOneWidget);
    expect(await preferences.readName(), 'Alex GC');
  });

  testWidgets('al reabrir la pantalla conserva el nombre guardado', (
    tester,
  ) async {
    await UserPreferences(SharedPreferencesAsync()).saveName('Alex GC');

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          preferences: UserPreferences(SharedPreferencesAsync()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Alex GC'), findsOneWidget);
  });

  testWidgets('el botón Configuración abre la pantalla desde el listado', (
    tester,
  ) async {
    await tester.pumpWidget(TaskFlowApp(repository: LocalTaskRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();

    expect(find.text('Configuración'), findsOneWidget);
    expect(find.text('Tu nombre'), findsOneWidget);
    expect(find.text('Estudiante'), findsOneWidget);
  });
}
