import 'package:sqflite/sqflite.dart';

import '../../models/food_card_model.dart';
import '../../repositories/food_card_repository.dart';

/// Servico com regras de negocio do vale alimentacao.
class FoodCardService {
  final FoodCardRepository _repository;

  FoodCardService({FoodCardRepository? repository})
      : _repository = repository ?? FoodCardRepository();

  Future<void> descontarSaldo({
    required int foodCardId,
    required double valor,
    DatabaseExecutor? executor,
  }) async {
    if (valor <= 0) return;
    await _repository.alterarSaldo(
      foodCardId,
      -valor,
      bloquearNegativo: true,
      executor: executor,
    );
  }

  /// 🆕 Adiciona saldo ao cartão (usado para reverter exclusões)
  Future<void> adicionarSaldo({
    required int foodCardId,
    required double valor,
    DatabaseExecutor? executor,
  }) async {
    if (valor <= 0) return;
    await _repository.alterarSaldo(
      foodCardId,
      valor, // delta positivo = adiciona
      bloquearNegativo: false,
      executor: executor,
    );
  }

  Future<int> processarRecargasRecorrentes({
    DateTime? referencia,
    DatabaseExecutor? executor,
  }) async {
    final db = executor;
    final hoje = referencia ?? DateTime.now();
    final competenciaAtual = _competencia(hoje);
    final cards = await _repository.listarAtivos();
    var recargas = 0;

    for (final card in cards) {
      if (!card.recorrente) continue;
      if (card.valorRecarga <= 0) continue;

      final ultimaCompetencia = card.ultimaRecargaCompetencia;
      if (ultimaCompetencia == competenciaAtual) continue;

      final diaRecarga = _normalizarDia(card.diaRecarga, hoje);
      if (hoje.day < diaRecarga) continue;

      await _repository.alterarSaldo(
        card.id!,
        card.valorRecarga,
        executor: db,
      );

      await _repository.atualizarUltimaRecargaCompetencia(
        card.id!,
        competenciaAtual,
        executor: db,
      );

      recargas++;
    }

    return recargas;
  }

  int _normalizarDia(int dia, DateTime data) {
    final ultimoDia = DateTime(data.year, data.month + 1, 0).day;
    if (dia < 1) return 1;
    if (dia > ultimoDia) return ultimoDia;
    return dia;
  }

  String _competencia(DateTime data) {
    final ano = data.year.toString().padLeft(4, '0');
    final mes = data.month.toString().padLeft(2, '0');
    return '$ano-$mes';
  }

  Future<Map<String, dynamic>> resumoDashboard() async {
    final cards = await _repository.listarAtivos();
    final totalSaldo = cards.fold<double>(0, (sum, item) => sum + item.saldoAtual);
    final totalRecarga = cards.fold<double>(0, (sum, item) => sum + item.valorRecarga);

    DateTime? proximaRecarga;
    for (final card in cards) {
      final data = _proximaRecarga(card);
      if (proximaRecarga == null || data.isBefore(proximaRecarga)) {
        proximaRecarga = data;
      }
    }

    return {
      'quantidade': cards.length,
      'saldoAtual': totalSaldo,
      'valorProximaRecarga': totalRecarga,
      'dataProximaRecarga': proximaRecarga == null
          ? ''
          : _toDateOnly(proximaRecarga),
    };
  }

  DateTime _proximaRecarga(FoodCardModel card) {
    final agora = DateTime.now();
    final diaAtualMes = _normalizarDia(card.diaRecarga, agora);
    var candidato = DateTime(agora.year, agora.month, diaAtualMes);
    if (!candidato.isAfter(agora)) {
      final proximoMes = DateTime(agora.year, agora.month + 1, 1);
      final dia = _normalizarDia(card.diaRecarga, proximoMes);
      candidato = DateTime(proximoMes.year, proximoMes.month, dia);
    }
    return candidato;
  }

  String _toDateOnly(DateTime data) {
    final ano = data.year.toString().padLeft(4, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final dia = data.day.toString().padLeft(2, '0');
    return '$ano-$mes-$dia';
  }
}
