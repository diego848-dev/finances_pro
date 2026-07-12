// lib/main.dart

import 'package:flutter/material.dart';

import 'core/database/database_helper.dart';
import 'core/services/credit_card_service.dart';
import 'core/services/food_card_service.dart';
import 'core/theme/app_theme.dart';
import 'views/main_screen.dart';
import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:provider/provider.dart';
import 'package:finances_pro/viewmodels/categoria_viewmodel.dart';
import 'package:finances_pro/viewmodels/dashboard_viewmodel.dart';
import 'package:finances_pro/viewmodels/food_card_viewmodel.dart';
import 'package:finances_pro/viewmodels/parcelamento_viewmodel.dart';
import 'package:finances_pro/viewmodels/recorrencia_viewmodel.dart';
import 'package:finances_pro/viewmodels/credit_card_viewmodel.dart';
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

  final categoriaViewModel = CategoriaViewModel();
  final dashboardViewModel = DashboardViewModel();

  final transacaoViewModel = TransacaoViewModel(
    onDashboardUpdate: () {
      Future.microtask(() {
        dashboardViewModel.carregarDashboard(); // 🔥 Só carrega o dashboard
      });
    },
  );

  final parcelamentoViewModel = ParcelamentoViewModel(
    onTransacoesUpdate: () {
      Future.microtask(() {
        transacaoViewModel.carregarTransacoes();
      });
    },
    onDashboardUpdate: () {
      Future.microtask(() {
        dashboardViewModel.carregarDashboard(); // 🔥 Só carrega o dashboard
      });
    },
  );

  final recorrenciaViewModel = RecorrenciaViewModel(
    onTransacoesUpdate: () {
      Future.microtask(() {
        transacaoViewModel.carregarTransacoes();
      });
    },
    onDashboardUpdate: () {
      Future.microtask(() {
        dashboardViewModel.carregarDashboard(); // 🔥 Só carrega o dashboard
      });
    },
  );

  final creditCardViewModel = CreditCardViewModel(
    onDashboardUpdate: () {
      Future.microtask(() {
        dashboardViewModel.carregarDashboard(); // 🔥 Só carrega o dashboard
      });
    },
    onTransacoesUpdate: () {
      Future.microtask(() {
        transacaoViewModel.carregarTransacoes();
      });
    },
  );

  final foodCardViewModel = FoodCardViewModel(
    onDashboardUpdate: () {
      Future.microtask(() {
        dashboardViewModel.carregarDashboard(); // 🔥 Só carrega o dashboard
      });
    },
  );

  await categoriaViewModel.carregarCategorias();
  await dashboardViewModel.carregarPreferencias();
  await FoodCardService().processarRecargasRecorrentes();
  await CreditCardService().processarFaturasVencidas();

  // Processa toda a automação financeira antes de exibir a UI
  await recorrenciaViewModel.processarRecorrencias(notificarMudancas: false);
  await parcelamentoViewModel.processarParcelamentos(notificarMudancas: false);

  // 🔥 Processa vencimentos UMA ÚNICA VEZ na inicialização
  await dashboardViewModel.processarVencimentos();

  await transacaoViewModel.carregarTransacoes();
  await dashboardViewModel.carregarDashboard();
  await recorrenciaViewModel.carregarRecorrencias();
  await parcelamentoViewModel.carregarParcelamentos();
  await creditCardViewModel.carregarDados();
  await foodCardViewModel.carregarCards();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: categoriaViewModel),
        ChangeNotifierProvider.value(value: dashboardViewModel),
        ChangeNotifierProvider.value(value: transacaoViewModel),
        ChangeNotifierProvider.value(value: parcelamentoViewModel),
        ChangeNotifierProvider.value(value: recorrenciaViewModel),
        ChangeNotifierProvider.value(value: creditCardViewModel),
        ChangeNotifierProvider.value(value: foodCardViewModel),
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
