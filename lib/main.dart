import 'package:flutter/material.dart';

import 'core/database/database_helper.dart';
import 'core/theme/app_theme.dart';
import 'views/main_screen.dart';
import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:provider/provider.dart';
import 'package:finances_pro/viewmodels/categoria_viewmodel.dart';
import 'package:finances_pro/viewmodels/transacao_viewmodel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa FFI no Linux/Windows/Mac
  if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  await DatabaseHelper.instance.database;
  await DatabaseHelper.instance.inicializarDadosPadrao();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => CategoriaViewModel()..carregarCategorias(),
        ),
        ChangeNotifierProvider(
          create: (_) => TransacaoViewModel()..carregarTransacoes(),
        ),
      ],
      child: const FinancesProApp(),
    ),
  );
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

