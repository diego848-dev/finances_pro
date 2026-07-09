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

  Future<void> processarRecargasVale() {
    return _foodCardService.processarRecargasRecorrentes();
  }
}
