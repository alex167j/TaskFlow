import 'package:shared_preferences/shared_preferences.dart';

/// Preferencias locales pequeñas y no sensibles.
///
/// Guarda solo el nombre visible de la persona; no representa una sesión
/// autenticada ni almacena contraseñas o tokens.
class UserPreferences {
  UserPreferences(this._preferences);

  final SharedPreferencesAsync _preferences;

  static const _nameKey = 'user_name';

  /// Devuelve el nombre guardado o «Estudiante» si todavía no hay ninguno.
  Future<String> readName() async =>
      await _preferences.getString(_nameKey) ?? 'Estudiante';

  /// Guarda el nombre sin espacios sobrantes en los extremos.
  Future<void> saveName(String name) async {
    await _preferences.setString(_nameKey, name.trim());
  }
}
