import 'package:flutter/material.dart';

import '../models/parcelamento_model.dart';
import '../repositories/parcelamento_repository.dart';

class ParcelamentoViewModel extends ChangeNotifier {
  final ParcelamentoRepository _repository = ParcelamentoRepository();

  List<ParcelamentoModel> _parcelamentos = [];
  List<ParcelamentoModel> get parcelamentos => _parcelamentos;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  final VoidCallback? onTransacoesUpdate;
  final VoidCallback? onDashboardUpdate;

  ParcelamentoViewModel({this.onTransacoesUpdate, this.onDashboardUpdate});

  Future<void> carregarParcelamentos() async {
    _isLoading = true;
    notifyListeners();

    _parcelamentos = await _repository.listar();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> adicionarParcelamento(ParcelamentoModel parcelamento) async {
    await _repository.inserir(parcelamento);
    await carregarParcelamentos();
  }

  Future<void> editarParcelamento(ParcelamentoModel parcelamento) async {
    await _repository.editar(parcelamento);
    await carregarParcelamentos();
  }

  Future<void> excluirParcelamento(int id) async {
    await _repository.excluir(id);
    await carregarParcelamentos();
  }

  Future<void> ativar(int id) async {
    await _repository.ativar(id);
    await carregarParcelamentos();
  }

  Future<void> desativar(int id) async {
    await _repository.desativar(id);
    await carregarParcelamentos();
  }

  Future<void> processarParcelamentos({bool notificarMudancas = true}) async {
    final geradas = await _repository.processarParcelamentos();
    if (geradas > 0 && notificarMudancas) {
      onTransacoesUpdate?.call();
      onDashboardUpdate?.call();
    }
    await carregarParcelamentos();
  }
}
