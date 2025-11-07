import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Um serviço para gerir e persistir o tema da aplicação (Claro, Escuro, Sistema).
///
/// Usa `ChangeNotifier` para que a UI possa "ouvir" as mudanças de tema
/// e `SharedPreferences` para salvar a escolha do usuário no dispositivo.
class ThemeService with ChangeNotifier {
  late SharedPreferences _prefs;
  
  // A chave usada para salvar o tema no SharedPreferences.
  static const String _themeKey = 'theme_mode';

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  ThemeService() {
    // Carrega a preferência de tema salva assim que o serviço é iniciado.
    _loadTheme();
  }

  /// Carrega o tema salvo no SharedPreferences.
  Future<void> _loadTheme() async {
    _prefs = await SharedPreferences.getInstance();
    // Lê a string do tema salvo (ex: "dark", "light").
    final themeString = _prefs.getString(_themeKey);

    // Converte a string de volta para um ThemeMode.
    if (themeString == 'light') {
      _themeMode = ThemeMode.light;
    } else if (themeString == 'dark') {
      _themeMode = ThemeMode.dark;
    } else {
      _themeMode = ThemeMode.system;
    }
    // Notifica todos os "ouvintes" (como o main.dart) sobre o tema carregado.
    notifyListeners();
  }

  /// Atualiza o tema e salva a nova preferência no SharedPreferences.
  Future<void> setTheme(ThemeMode themeMode) async {
    if (_themeMode == themeMode) return; // Não faz nada se o tema já for o mesmo.

    _themeMode = themeMode;
    
    // Salva a preferência como uma string.
    String themeString;
    if (themeMode == ThemeMode.light) {
      themeString = 'light';
    } else if (themeMode == ThemeMode.dark) {
      themeString = 'dark';
    } else {
      themeString = 'system';
    }
    
    await _prefs.setString(_themeKey, themeString);
    
    // Notifica todos os "ouvintes" para que a UI possa ser reconstruída com o novo tema.
    notifyListeners();
  }
}