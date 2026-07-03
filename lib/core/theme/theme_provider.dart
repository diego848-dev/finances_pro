import 'package:flutter/material.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;

  // Retorna o tema atual
  ThemeMode get themeMode => _themeMode;

  // Verifica se está no modo escuro
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  // Define um tema específico
  void setTheme(ThemeMode mode) {
    if (_themeMode == mode) return;

    _themeMode = mode;
    notifyListeners();
  }

  // Alterna entre claro e escuro
  void toggleTheme() {
    if (_themeMode == ThemeMode.dark) {
      _themeMode = ThemeMode.light;
    } else {
      _themeMode = ThemeMode.dark;
    }

    notifyListeners();
  }

  // Volta a seguir o tema do sistema
  void useSystemTheme() {
    _themeMode = ThemeMode.system;
    notifyListeners();
  }
}