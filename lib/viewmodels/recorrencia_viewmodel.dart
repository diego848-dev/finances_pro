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

  RecorrenciaViewModel({this.onTransacoesUpdate, this.onDashboardUpdate});

  Future<void> carregarRecorrencias() async {
    _isLoading = true;
    notifyListeners();

    _recorrencias = await _repository.listar();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> adicionarRecorrencia(RecorrenciaModel recorrencia) async {
    await _repository.inserir(recorrencia);
    await carregarRecorrencias();
  }

  Future<void> editarRecorrencia(RecorrenciaModel recorrencia) async {
    await _repository.atualizar(recorrencia);
    await carregarRecorrencias();
  }

  Future<void> excluirRecorrencia(int id) async {
    await _repository.excluir(id);
    await carregarRecorrencias();
  }

  Future<void> ativarRecorrencia(int id) async {
    await _repository.ativar(id);
    await carregarRecorrencias();
  }

  Future<void> desativarRecorrencia(int id) async {
    await _repository.desativar(id);
    await carregarRecorrencias();
  }

  /// Processa recorrências ativas e gera transações pendentes para o mês atual.
  /// Se transações foram geradas, notifica TransacaoViewModel e DashboardViewModel.
  Future<void> processarRecorrencias({bool notificarMudancas = true}) async {
    final geradas = await _repository.processarRecorrencias();
    if (geradas > 0 && notificarMudancas) {
      onTransacoesUpdate?.call();
      onDashboardUpdate?.call();
    }
    await carregarRecorrencias();
  }
}
