import 'package:flutter/material.dart';

import '../core/services/food_card_service.dart';
import '../models/food_card_model.dart';
import '../repositories/food_card_repository.dart';

/// ViewModel do modulo de vale alimentacao.
class FoodCardViewModel extends ChangeNotifier {
  final FoodCardRepository _repository;
  final FoodCardService _service;
  final VoidCallback? onDashboardUpdate;

  FoodCardViewModel({
    FoodCardRepository? repository,
    FoodCardService? service,
    this.onDashboardUpdate,
  })  : _repository = repository ?? FoodCardRepository(),
        _service = service ?? FoodCardService();

  List<FoodCardModel> _cards = [];
  List<FoodCardModel> get cards => _cards;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> carregarCards() async {
    _isLoading = true;
    notifyListeners();

    _cards = await _repository.listar();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> adicionarCard(FoodCardModel card) async {
    await _repository.inserir(card);
    await carregarCards();
    onDashboardUpdate?.call();
  }

  Future<void> atualizarCard(FoodCardModel card) async {
    await _repository.atualizar(card);
    await carregarCards();
    onDashboardUpdate?.call();
  }

  Future<void> excluirCard(int id) async {
    await _repository.excluir(id);
    await carregarCards();
    onDashboardUpdate?.call();
  }

  Future<void> processarRecargas() async {
    final recargas = await _service.processarRecargasRecorrentes();
    if (recargas > 0) {
      await carregarCards();
      onDashboardUpdate?.call();
    }
  }
}
