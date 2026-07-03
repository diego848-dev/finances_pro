import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'views/main_screen.dart';

void main() {
  runApp(const FinancesProApp());
}

class FinancesProApp extends StatelessWidget {
  const FinancesProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Finances Pro',
      debugShowCheckedModeBanner: false,

      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,

      home: const MainScreen(),
    );
  }
}