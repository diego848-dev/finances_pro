import 'package:sqflite/sqflite.dart';

import '../../models/credit_card_installment_model.dart';
import '../../models/credit_card_invoice_model.dart';
import '../../repositories/credit_card_invoice_repository.dart';
import '../../repositories/credit_card_repository.dart';

/// Resultado consolidado de uma compra no cartao.
class CreditCardPurchaseResult {
  final List<CreditCardInvoiceModel> invoices;
  final List<CreditCardInstallmentModel> installments;

  const CreditCardPurchaseResult({
    required this.invoices,
    required this.installments,
  });
}

/// Servico de regras de negocio do modulo de cartao de credito.
class CreditCardService {
  final CreditCardRepository _cardRepository;
  final CreditCardInvoiceRepository _invoiceRepository;

  CreditCardService({
    CreditCardRepository? cardRepository,
    CreditCardInvoiceRepository? invoiceRepository,
  }) : _cardRepository = cardRepository ?? CreditCardRepository(),
       _invoiceRepository = invoiceRepository ?? CreditCardInvoiceRepository();

  Future<CreditCardPurchaseResult> registrarCompra({
    required int cartaoId,
    required String descricao,
    required DateTime dataCompra,
    required double valorTotal,
    required int quantidadeParcelas,
    DatabaseExecutor? executor,
  }) async {
    final db = executor;
    final card = await _cardRepository.buscarPorId(cartaoId, executor: db);
    if (card == null) {
      throw StateError('Cartao nao encontrado.');
    }

    if (valorTotal <= 0) {
      throw StateError('Valor da compra deve ser positivo.');
    }

    if (card.limiteDisponivel < valorTotal) {
      throw StateError('Limite insuficiente para a compra.');
    }

    final parcelas = quantidadeParcelas <= 0 ? 1 : quantidadeParcelas;
    final valorParcela = valorTotal / parcelas;

    await _cardRepository.ajustarLimiteUtilizado(
      cartaoId,
      valorTotal,
      executor: db,
    );

    final createdInvoices = <CreditCardInvoiceModel>[];
    final createdInstallments = <CreditCardInstallmentModel>[];

    for (var numero = 1; numero <= parcelas; numero++) {
      final competenciaDate = _adicionarMeses(dataCompra, numero - 1);
      final competencia = _competencia(competenciaDate);
      final fechamento = _fechamento(card.diaFechamento, competenciaDate);
      final vencimento = _vencimento(card.diaVencimento, competenciaDate);

      final valor = numero == parcelas
          ? (valorTotal - (valorParcela * (parcelas - 1)))
          : valorParcela;

      await _invoiceRepository.incrementarValorFatura(
        cartaoId,
        competencia,
        valor,
        fechamento: fechamento,
        vencimento: vencimento,
        executor: db,
      );

      final invoice = await _invoiceRepository.buscarPorCartaoECompetencia(
        cartaoId,
        competencia,
        executor: db,
      );

      if (invoice == null) continue;
      createdInvoices.add(invoice);

      final installment = CreditCardInstallmentModel(
        cartaoId: cartaoId,
        invoiceId: invoice.id!,
        descricaoCompra: descricao,
        numero: numero,
        quantidade: parcelas,
        valor: valor,
        competencia: competencia,
      );

      final id = await _invoiceRepository.inserirParcela(
        installment,
        executor: db,
      );

      createdInstallments.add(
        CreditCardInstallmentModel.fromMap({
          ...installment.toMap(),
          'id': id,
        }),
      );
    }

    return CreditCardPurchaseResult(
      invoices: createdInvoices,
      installments: createdInstallments,
    );
  }

  Future<void> pagarFatura({
    required int invoiceId,
    required String contaOrigem,
    required DateTime dataPagamento,
    DatabaseExecutor? executor,
  }) async {
    final db = executor;
    final invoice = await _invoiceRepository.buscarPorId(invoiceId, executor: db);
    if (invoice == null) {
      throw StateError('Fatura nao encontrada.');
    }

    if (invoice.status == CreditCardInvoiceStatus.paga) {
      return;
    }

    await _invoiceRepository.marcarFaturaComoPaga(
      invoiceId,
      contaOrigem: contaOrigem,
      dataPagamento: _toDateOnly(dataPagamento),
      executor: db,
    );

    await _cardRepository.ajustarLimiteUtilizado(
      invoice.cartaoId,
      -invoice.valorTotal,
      executor: db,
    );
  }

  DateTime _adicionarMeses(DateTime data, int meses) {
    final totalMeses = (data.month - 1) + meses;
    final ano = data.year + (totalMeses ~/ 12);
    final mes = (totalMeses % 12) + 1;
    final ultimoDiaMes = DateTime(ano, mes + 1, 0).day;
    final dia = data.day > ultimoDiaMes ? ultimoDiaMes : data.day;
    return DateTime(ano, mes, dia);
  }

  String _competencia(DateTime data) {
    final ano = data.year.toString().padLeft(4, '0');
    final mes = data.month.toString().padLeft(2, '0');
    return '$ano-$mes';
  }

  String _toDateOnly(DateTime data) {
    final ano = data.year.toString().padLeft(4, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final dia = data.day.toString().padLeft(2, '0');
    return '$ano-$mes-$dia';
  }

  String _fechamento(int diaFechamento, DateTime data) {
    final ultimoDia = DateTime(data.year, data.month + 1, 0).day;
    final dia = diaFechamento > ultimoDia ? ultimoDia : diaFechamento;
    return _toDateOnly(DateTime(data.year, data.month, dia));
  }

  String _vencimento(int diaVencimento, DateTime data) {
    final nextMonth = DateTime(data.year, data.month + 1, 1);
    final ultimoDia = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;
    final dia = diaVencimento > ultimoDia ? ultimoDia : diaVencimento;
    return _toDateOnly(DateTime(nextMonth.year, nextMonth.month, dia));
  }
}
