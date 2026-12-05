import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:taskflow/core/user_preferences.dart';

void main() {
  setUp(() {
    // Sustituye el almacenamiento del sistema por uno en memoria.
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('devuelve Estudiante cuando no hay nombre guardado', () async {
    final preferences = UserPreferences(SharedPreferencesAsync());

    expect(await preferences.readName(), 'Estudiante');
  });

  test('guarda el nombre sin espacios y lo recupera', () async {
    final preferences = UserPreferences(SharedPreferencesAsync());

    await preferences.saveName('  Ana  ');

    expect(await preferences.readName(), 'Ana');
  });

  test('una nueva instancia lee el valor persistido', () async {
    await UserPreferences(SharedPreferencesAsync()).saveName('Alex GC');

    final reopened = UserPreferences(SharedPreferencesAsync());

    expect(await reopened.readName(), 'Alex GC');
  });
}
