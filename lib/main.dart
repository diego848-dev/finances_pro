import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'package:finances_pro/viewmodels/categoria_viewmodel.dart';
import 'package:finances_pro/viewmodels/comunicacao_viewmodel.dart';
import 'package:finances_pro/viewmodels/credit_card_viewmodel.dart';
import 'package:finances_pro/viewmodels/dashboard_viewmodel.dart';
import 'package:finances_pro/viewmodels/food_card_viewmodel.dart';
import 'package:finances_pro/viewmodels/notification_viewmodel.dart';
import 'package:finances_pro/viewmodels/parcelamento_viewmodel.dart';
import 'package:finances_pro/viewmodels/pending_launch_viewmodel.dart';
import 'package:finances_pro/viewmodels/recorrencia_viewmodel.dart';
import 'package:finances_pro/viewmodels/transacao_viewmodel.dart';
import 'package:finances_pro/viewmodels/ai_assistant_viewmodel.dart';
import 'core/database/database_helper.dart';
import 'core/services/credit_card_service.dart';
import 'core/services/food_card_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/recorrencia_background_worker.dart';
import 'core/theme/app_theme.dart';
import 'views/main_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  tz.initializeTimeZones();

  if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  await DatabaseHelper.instance.database;
  await DatabaseHelper.instance.inicializarDadosPadrao();

  final categoriaViewModel = CategoriaViewModel();
  final dashboardViewModel = DashboardViewModel();
  final comunicacaoViewModel = ComunicacaoViewModel();
  final aiAssistantViewModel = AIAssistantViewModel();

  final transacaoViewModel = TransacaoViewModel(
    onDashboardUpdate: () {
      Future.microtask(() {
        dashboardViewModel.carregarDashboard();
        aiAssistantViewModel.refreshSmartTips(force: true);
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
        dashboardViewModel.carregarDashboard();
        aiAssistantViewModel.refreshSmartTips(force: true);
      });
    },
  );

  final pendingLaunchViewModel = PendingLaunchViewModel();

  final recorrenciaViewModel = RecorrenciaViewModel(
    onTransacoesUpdate: () {
      Future.microtask(() {
        transacaoViewModel.carregarTransacoes();
      });
    },
    onDashboardUpdate: () {
      Future.microtask(() {
        dashboardViewModel.carregarDashboard();
        aiAssistantViewModel.refreshSmartTips(force: true);
      });
    },
    onPendingLaunchesUpdate: () {
      Future.microtask(() {
        pendingLaunchViewModel.carregarPendencias();
      });
    },
  );

  final creditCardViewModel = CreditCardViewModel(
    onDashboardUpdate: () {
      Future.microtask(() {
        dashboardViewModel.carregarDashboard();
        aiAssistantViewModel.refreshSmartTips(force: true);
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
        dashboardViewModel.carregarDashboard();
        aiAssistantViewModel.refreshSmartTips(force: true);
      });
    },
  );

  // Solicitar permissão de notificações (Android 13+)
  final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

  const iosSettings = DarwinInitializationSettings(
    requestAlertPermission: true,
    requestBadgePermission: true,
    requestSoundPermission: true,
  );

  const settings = InitializationSettings(
    android: androidSettings,
    iOS: iosSettings,
  );

  await flutterLocalNotificationsPlugin.initialize(settings);

  // Solicita permissão no Android 13+
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.requestNotificationsPermission();

  await categoriaViewModel.carregarCategorias();
  await dashboardViewModel.carregarPreferencias();

  await FoodCardService().processarRecargasRecorrentes();
  await CreditCardService().processarFaturasVencidas();

  // Carrega histórico para saber se já confirmou hoje
  await comunicacaoViewModel.carregarHistorico();

  // ============================================================
  // RECORRÊNCIAS
  // ============================================================
  // No startup, gera apenas pendências (nunca transações automáticas).
  await recorrenciaViewModel.carregarRecorrencias();
  await recorrenciaViewModel.processarRecorrencias(notificarMudancas: true);

  // ============================================================
  // PROCESSAR PARCELAMENTOS
  // ============================================================

  await parcelamentoViewModel.processarParcelamentos(notificarMudancas: true);

  await parcelamentoViewModel.carregarParcelamentos();

  // ============================================================
  // ATUALIZAÇÕES FINAIS
  // ============================================================

  await dashboardViewModel.processarVencimentos();
  await transacaoViewModel.carregarTransacoes();
  await dashboardViewModel.carregarDashboard();
  await creditCardViewModel.carregarDados();
  await foodCardViewModel.carregarCards();
  await aiAssistantViewModel.initialize();

  // ============================================================
  // NOTIFICAÇÕES
  // ============================================================

  final notificationService = NotificationService();
  await notificationService.initialize();
  await RecorrenciaBackgroundWorker.initialize();

  final notificationViewModel = NotificationViewModel();
  notificationViewModel.initialize();

  await pendingLaunchViewModel.initialize();
  recorrenciaViewModel.startForegroundMonitoring();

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
        ChangeNotifierProvider.value(value: notificationViewModel),
        ChangeNotifierProvider.value(value: comunicacaoViewModel),
        ChangeNotifierProvider.value(value: pendingLaunchViewModel),
        ChangeNotifierProvider.value(value: aiAssistantViewModel),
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
