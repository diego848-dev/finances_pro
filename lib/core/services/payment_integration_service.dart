import 'package:sqflite/sqflite.dart';

import '../../core/constants/pagamento_tipo.dart';
import '../../models/transacao_model.dart';
import 'credit_card_service.dart';
import 'food_card_service.dart';

/// Servico de integracao que aplica os efeitos financeiros conforme pagamento.
class PaymentIntegrationService {
  final CreditCardService _creditCardService;
  final FoodCardService _foodCardService;

  PaymentIntegrationService({
    CreditCardService? creditCardService,
    FoodCardService? foodCardService,
  })  : _creditCardService = creditCardService ?? CreditCardService(),
        _foodCardService = foodCardService ?? FoodCardService();

  Future<void> aplicarAoCriarTransacao({
    required TransacaoModel transacao,
    DatabaseExecutor? executor,
  }) async {
    if (transacao.tipo != 'Despesa') return;

    final tipo = pagamentoTipoFromDb(transacao.formaPagamento);
    switch (tipo) {
      case PagamentoTipo.credito:
        final cardId = transacao.cartaoCreditoId;
        if (cardId == null) {
          throw StateError('Selecione um cartao de credito para pagamento no credito.');
        }

        await _creditCardService.registrarCompra(
          cartaoId: cardId,
          descricao: transacao.descricao,
          dataCompra: DateTime.tryParse(transacao.data) ?? DateTime.now(),
          valorTotal: transacao.valor,
          quantidadeParcelas: transacao.quantidadeParcelas,
          executor: executor,
        );
        break;
      case PagamentoTipo.cartaoAlimentacao:
        final foodCardId = transacao.foodCardId;
        if (foodCardId == null) {
          throw StateError('Selecione um cartao de vale alimentacao.');
        }
        await _foodCardService.descontarSaldo(
          foodCardId: foodCardId,
          valor: transacao.valor,
          executor: executor,
        );
        break;
      case PagamentoTipo.dinheiro:
      case PagamentoTipo.pix:
      case PagamentoTipo.debito:
        break;
    }
  }

  /// Reverte os efeitos de uma transação que será excluída
  Future<void> reverterAoExcluirTransacao({
    required TransacaoModel transacao,
    DatabaseExecutor? executor,
  }) async {
    print('🔄 reverterAoExcluirTransacao() chamado');
    print('📊 Transação: ${transacao.descricao}');
    print('📊 Tipo: ${transacao.tipo}');
    print('📊 FoodCardId: ${transacao.foodCardId}');
    print('📊 Forma pagamento: ${transacao.formaPagamento}');
    print('📊 Executor: ${executor != null ? "fornecido" : "null"}');
    
    if (transacao.tipo != 'Despesa') {
      print('ℹ️ Não é despesa, ignorando');
      return;
    }

    final tipo = pagamentoTipoFromDb(transacao.formaPagamento);
    print('📊 Tipo de pagamento: $tipo');
    
    switch (tipo) {
      case PagamentoTipo.credito:
        final cardId = transacao.cartaoCreditoId;
        if (cardId == null) return;

        await _creditCardService.reverterCompra(
          cartaoId: cardId,
          descricao: transacao.descricao,
          dataCompra: DateTime.tryParse(transacao.data) ?? DateTime.now(),
          valorTotal: transacao.valor,
          quantidadeParcelas: transacao.quantidadeParcelas,
          executor: executor,
        );
        break;
        
      case PagamentoTipo.cartaoAlimentacao:
        final foodCardId = transacao.foodCardId;
        if (foodCardId == null) {
          print('⚠️ FoodCardId é null, ignorando');
          return;
        }
        
        print('🍽️ Devolvendo saldo ao cartão alimentação ID: $foodCardId');
        print('💰 Valor a devolver: R\$ ${transacao.valor}');
        
        try {
          await _foodCardService.adicionarSaldo(
            foodCardId: foodCardId,
            valor: transacao.valor,
            executor: executor,
          );
          print('✅ Saldo devolvido com sucesso!');
        } catch (e) {
          print('❌ Erro ao devolver saldo: $e');
          rethrow;
        }
        break;
        
      default:
        print('ℹ️ Tipo de pagamento sem reversão: $tipo');
        break;
    }
  }

  /// Reverte os efeitos de uma transação antiga e aplica os da nova (edição)
  Future<void> reverterEAplicarAoEditarTransacao({
    required TransacaoModel transacaoAntiga,
    required TransacaoModel transacaoNova,
    DatabaseExecutor? executor,
  }) async {
    // Primeiro, reverte a transação antiga
    await reverterAoExcluirTransacao(
      transacao: transacaoAntiga,
      executor: executor,
    );
    
    // Depois, aplica a nova transação
    await aplicarAoCriarTransacao(
      transacao: transacaoNova,
      executor: executor,
    );
  }

  Future<void> processarRecargasVale() {
    return _foodCardService.processarRecargasRecorrentes();
  }
}