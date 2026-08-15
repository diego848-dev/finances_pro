import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../../repositories/pending_launch_repository.dart';
import '../../repositories/recorrencia_repository.dart';
import 'notification_service.dart';

class RecorrenciaBackgroundWorker {
  static const String taskName = 'finances_pro_recorrencia_check';

  static Future<void> initialize() async {
    if (!_isMobile) return;

    await Workmanager().initialize(callbackDispatcher, isInDebugMode: false);

    await Workmanager().registerPeriodicTask(
      taskName,
      taskName,
      frequency: const Duration(hours: 1),
      constraints: Constraints(networkType: NetworkType.not_required),
      existingWorkPolicy: ExistingWorkPolicy.keep,
    );
  }

  static bool get _isMobile => Platform.isAndroid || Platform.isIOS;
}

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();

    if (task != RecorrenciaBackgroundWorker.taskName) {
      return Future.value(true);
    }

    final recorrenciaRepository = RecorrenciaRepository();
    final pendingRepository = PendingLaunchRepository();

    final geradas = await recorrenciaRepository.processarRecorrencias();
    if (geradas <= 0) {
      return Future.value(true);
    }

    final pendencias = await pendingRepository.listarPendentes();
    if (pendencias.isEmpty) {
      return Future.value(true);
    }

    final primeira = pendencias.first;

    final notificationService = NotificationService();
    await notificationService.initialize();
    await notificationService.showNotification(
      id: 'pending_launch_bg_${primeira.id ?? primeira.sourceId}'.hashCode
          .abs(),
      title: 'Lançamento pendente',
      body: '${primeira.description} está aguardando sua confirmação.',
      payload: 'pending_launch:${primeira.id}',
    );

    return Future.value(true);
  });
}
