import 'dart:async';

import 'package:flutter/material.dart';

import '../models/recorrencia_model.dart';
import '../repositories/recorrencia_repository.dart';

class RecorrenciaViewModel extends ChangeNotifier {
  final RecorrenciaRepository _repository = RecorrenciaRepository();

  List<RecorrenciaModel> _recorrencias = [];
  List<RecorrenciaModel> get recorrencias => _recorrencias;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  final VoidCallback? onTransacoesUpdate;
  final VoidCallback? onDashboardUpdate;
  final VoidCallback? onPendingLaunchesUpdate;

  Timer? _foregroundMonitor;
  bool _isProcessing = false;

  RecorrenciaViewModel({
    this.onTransacoesUpdate,
    this.onDashboardUpdate,
    this.onPendingLaunchesUpdate,
  });

  Future<void> carregarRecorrencias() async {
    _isLoading = true;
    notifyListeners();

    _recorrencias = await _repository.listar();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> adicionarRecorrencia(RecorrenciaModel recorrencia) async {
    await _repository.inserir(recorrencia);
    await processarRecorrencias();
  }

  Future<void> editarRecorrencia(RecorrenciaModel recorrencia) async {
    await _repository.atualizar(recorrencia);
    await processarRecorrencias();
  }

  Future<void> excluirRecorrencia(int id) async {
    await _repository.excluir(id);
    await carregarRecorrencias();
  }

  Future<void> ativarRecorrencia(int id) async {
    await _repository.ativar(id);
    await processarRecorrencias();
  }

  Future<void> desativarRecorrencia(int id) async {
    await _repository.desativar(id);
    await carregarRecorrencias();
  }

  /// Processa recorrências ativas e cria avisos pendentes.
  Future<void> processarRecorrencias({bool notificarMudancas = true}) async {
    if (_isProcessing) return;

    _isProcessing = true;
    try {
      final geradas = await _repository.processarRecorrencias();
      await carregarRecorrencias();

      if (geradas > 0) {
        onPendingLaunchesUpdate?.call();
      }
    } finally {
      _isProcessing = false;
    }
  }

  /// Retorna a quantidade de transações geradas (sem notificar)
  Future<int> processarRecorrenciasGetCount() async {
    return await _repository.processarRecorrencias();
  }

  void startForegroundMonitoring({
    Duration interval = const Duration(minutes: 1),
  }) {
    _foregroundMonitor?.cancel();
    _foregroundMonitor = Timer.periodic(interval, (_) async {
      await processarRecorrencias(notificarMudancas: false);
    });
  }

  @override
  void dispose() {
    _foregroundMonitor?.cancel();
    super.dispose();
  }
}
