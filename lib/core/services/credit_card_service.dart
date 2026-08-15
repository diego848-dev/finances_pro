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
    final competenciaInicialDate = _competenciaInicialCompra(
      dataCompra,
      card.diaFechamento,
    );

    await _cardRepository.ajustarLimiteUtilizado(
      cartaoId,
      valorTotal,
      executor: db,
    );

    final createdInvoices = <CreditCardInvoiceModel>[];
    final createdInstallments = <CreditCardInstallmentModel>[];

    for (var numero = 1; numero <= parcelas; numero++) {
      final competenciaDate = _adicionarMeses(
        competenciaInicialDate,
        numero - 1,
      );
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
        CreditCardInstallmentModel.fromMap({...installment.toMap(), 'id': id}),
      );
    }

    return CreditCardPurchaseResult(
      invoices: createdInvoices,
      installments: createdInstallments,
    );
  }

  Future<void> reverterCompra({
    required int cartaoId,
    required String descricao,
    required DateTime dataCompra,
    required double valorTotal,
    required int quantidadeParcelas,
    DatabaseExecutor? executor,
  }) async {
    final db = executor;
    final parcelas = quantidadeParcelas <= 0 ? 1 : quantidadeParcelas;
    final card = await _cardRepository.buscarPorId(cartaoId, executor: db);
    final competenciaInicial = _competencia(
      _competenciaInicialCompra(dataCompra, card?.diaFechamento ?? 31),
    );

    final installments = await _invoiceRepository.buscarParcelasPorCompra(
      cartaoId: cartaoId,
      descricaoCompra: descricao,
      quantidade: parcelas,
      competenciaInicial: competenciaInicial,
      valorTotal: valorTotal,
      executor: db,
    );

    var limiteARestituir = 0.0;
    for (final installment in installments) {
      await _invoiceRepository.decrementarValorFatura(
        cartaoId,
        installment.competencia,
        installment.valor,
        executor: db,
      );
      if (installment.status == CreditCardInstallmentStatus.aberta) {
        limiteARestituir += installment.valor;
      }
    }

    if (installments.isNotEmpty) {
      final ids = installments
          .map((installment) => installment.id)
          .whereType<int>()
          .toList();
      await _invoiceRepository.excluirParcelasPorIds(ids, executor: db);

      final invoiceIds = installments.map((i) => i.invoiceId).toSet();
      for (final invoiceId in invoiceIds) {
        await _invoiceRepository.limparFaturaSeVazia(invoiceId, executor: db);
      }
    }

    final ajusteLimite = installments.isNotEmpty
        ? limiteARestituir
        : valorTotal;
    if (ajusteLimite > 0) {
      await _cardRepository.ajustarLimiteUtilizado(
        cartaoId,
        -ajusteLimite,
        executor: db,
      );
    }
  }

  Future<CreditCardInvoiceModel> criarFaturaManual({
    required int cartaoId,
    required String competencia,
    required DateTime vencimento,
    double valorInicial = 0,
    DatabaseExecutor? executor,
  }) async {
    final db = executor;
    final card = await _cardRepository.buscarPorId(cartaoId, executor: db);
    if (card == null) {
      throw StateError('Cartao nao encontrado.');
    }

    final existente = await _invoiceRepository.buscarPorCartaoECompetencia(
      cartaoId,
      competencia,
      executor: db,
    );
    if (existente != null) {
      throw StateError('Ja existe fatura para a competencia $competencia.');
    }

    final competenciaDate = _parseCompetencia(competencia);
    final fechamento = _fechamento(card.diaFechamento, competenciaDate);

    return _invoiceRepository.criarOuAtualizarFatura(
      CreditCardInvoiceModel(
        cartaoId: cartaoId,
        competencia: competencia,
        fechamento: fechamento,
        vencimento: _toDateOnly(vencimento),
        valorTotal: valorInicial < 0 ? 0 : valorInicial,
      ),
      executor: db,
    );
  }

  Future<void> pagarFatura({
    required int invoiceId,
    required String contaOrigem,
    required DateTime dataPagamento,
    double? valor,
    DatabaseExecutor? executor,
  }) async {
    final db = executor;
    final invoice = await _invoiceRepository.buscarPorId(
      invoiceId,
      executor: db,
    );
    if (invoice == null) {
      throw StateError('Fatura nao encontrada.');
    }

    if (!invoice.podePagar) {
      return;
    }

    final saldo = invoice.saldoDevedor;
    final valorPagamento = valor ?? saldo;

    if (valorPagamento <= 0) {
      throw StateError('Valor do pagamento deve ser positivo.');
    }

    if (valorPagamento > saldo + 0.009) {
      throw StateError('Valor do pagamento excede o saldo devedor.');
    }

    final novoValorPago = invoice.valorPago + valorPagamento;
    final quitada = (saldo - valorPagamento).abs() < 0.009;
    final novoStatus = quitada
        ? CreditCardInvoiceStatus.paga
        : CreditCardInvoiceStatus.parcialmentePaga;

    await _invoiceRepository.registrarPagamento(
      invoiceId: invoiceId,
      valorPago: novoValorPago,
      contaOrigem: contaOrigem,
      dataPagamento: _toDateOnly(dataPagamento),
      novoStatus: novoStatus,
      executor: db,
    );

    await _cardRepository.ajustarLimiteUtilizado(
      invoice.cartaoId,
      -valorPagamento,
      executor: db,
    );
  }

  Future<int> processarFaturasVencidas({
    DateTime? referencia,
    DatabaseExecutor? executor,
  }) async {
    final db = executor;
    final hoje = referencia ?? DateTime.now();
    final hojeDate = DateTime(hoje.year, hoje.month, hoje.day);
    final pendentes = await _invoiceRepository.listarFaturasPendentes(
      executor: db,
    );
    var processadas = 0;

    for (final invoice in pendentes) {
      if (!invoice.podePagar) continue;

      final vencimento = DateTime.tryParse(invoice.vencimento);
      if (vencimento == null) continue;

      final vencimentoDate = DateTime(
        vencimento.year,
        vencimento.month,
        vencimento.day,
      );
      if (!vencimentoDate.isBefore(hojeDate)) continue;

      final saldo = invoice.saldoDevedor;
      if (saldo <= 0) continue;

      final card = await _cardRepository.buscarPorId(
        invoice.cartaoId,
        executor: db,
      );
      if (card == null) continue;

      final proximaCompetenciaDate = _adicionarMeses(
        _parseCompetencia(invoice.competencia),
        1,
      );
      final proximaCompetencia = _competencia(proximaCompetenciaDate);

      await _invoiceRepository.incrementarValorFatura(
        invoice.cartaoId,
        proximaCompetencia,
        saldo,
        fechamento: _fechamento(card.diaFechamento, proximaCompetenciaDate),
        vencimento: _vencimento(card.diaVencimento, proximaCompetenciaDate),
        executor: db,
      );

      final proximaFatura = await _invoiceRepository
          .buscarPorCartaoECompetencia(
            invoice.cartaoId,
            proximaCompetencia,
            executor: db,
          );

      if (proximaFatura != null) {
        await _invoiceRepository.inserirParcela(
          CreditCardInstallmentModel(
            cartaoId: invoice.cartaoId,
            invoiceId: proximaFatura.id!,
            descricaoCompra: 'Saldo anterior fatura ${invoice.competencia}',
            numero: 1,
            quantidade: 1,
            valor: saldo,
            competencia: proximaCompetencia,
          ),
          executor: db,
        );
      }

      await _invoiceRepository.atualizarFatura(
        invoice.copyWith(
          valorRolado: invoice.valorRolado + saldo,
          status: CreditCardInvoiceStatus.rolada,
        ),
        executor: db,
      );

      processadas++;
    }

    return processadas;
  }

  Future<void> parcelarSaldoDevedor({
    required int invoiceId,
    required int quantidadeParcelas,
    required double taxaJurosMensal,
    DatabaseExecutor? executor,
  }) async {
    final db = executor;
    final invoice = await _invoiceRepository.buscarPorId(
      invoiceId,
      executor: db,
    );
    if (invoice == null) {
      throw StateError('Fatura nao encontrada.');
    }

    if (!invoice.podePagar) {
      throw StateError('Esta fatura nao possui saldo para parcelar.');
    }

    final parcelas = quantidadeParcelas <= 0 ? 1 : quantidadeParcelas;
    final saldo = invoice.saldoDevedor;
    if (saldo <= 0) {
      throw StateError('Saldo devedor invalido para parcelamento.');
    }

    final card = await _cardRepository.buscarPorId(
      invoice.cartaoId,
      executor: db,
    );
    if (card == null) {
      throw StateError('Cartao nao encontrado.');
    }

    final taxa = taxaJurosMensal < 0 ? 0 : taxaJurosMensal;
    final totalComJuros = saldo * (1 + (taxa / 100) * parcelas);
    final valorParcela = totalComJuros / parcelas;
    final competenciaBase = _parseCompetencia(invoice.competencia);

    for (var numero = 1; numero <= parcelas; numero++) {
      final competenciaDate = _adicionarMeses(competenciaBase, numero);
      final competencia = _competencia(competenciaDate);
      final valor = numero == parcelas
          ? (totalComJuros - (valorParcela * (parcelas - 1)))
          : valorParcela;

      await _invoiceRepository.incrementarValorFatura(
        invoice.cartaoId,
        competencia,
        valor,
        fechamento: _fechamento(card.diaFechamento, competenciaDate),
        vencimento: _vencimento(card.diaVencimento, competenciaDate),
        executor: db,
      );

      final faturaDestino = await _invoiceRepository
          .buscarPorCartaoECompetencia(
            invoice.cartaoId,
            competencia,
            executor: db,
          );

      if (faturaDestino == null) continue;

      await _invoiceRepository.inserirParcela(
        CreditCardInstallmentModel(
          cartaoId: invoice.cartaoId,
          invoiceId: faturaDestino.id!,
          descricaoCompra:
              'Parcelamento fatura ${invoice.competencia} ($numero/$parcelas)',
          numero: numero,
          quantidade: parcelas,
          valor: valor,
          competencia: competencia,
        ),
        executor: db,
      );
    }

    await _invoiceRepository.atualizarFatura(
      invoice.copyWith(
        valorRolado: invoice.valorRolado + saldo,
        status: CreditCardInvoiceStatus.parcelada,
      ),
      executor: db,
    );
  }

  Future<void> excluirFatura({
    required int invoiceId,
    DatabaseExecutor? executor,
  }) async {
    final db = executor;
    final invoice = await _invoiceRepository.buscarPorId(
      invoiceId,
      executor: db,
    );
    if (invoice == null) {
      throw StateError('Fatura nao encontrada.');
    }

    final deveAjustarLimite =
        invoice.status != CreditCardInvoiceStatus.paga &&
        invoice.status != CreditCardInvoiceStatus.rolada &&
        invoice.status != CreditCardInvoiceStatus.parcelada;

    if (deveAjustarLimite) {
      final limiteAReduzir = invoice.valorTotal - invoice.valorPago;
      if (limiteAReduzir > 0) {
        await _cardRepository.ajustarLimiteUtilizado(
          invoice.cartaoId,
          -limiteAReduzir,
          executor: db,
        );
      }
    }

    await _invoiceRepository.excluirFatura(invoiceId, executor: db);
  }

  DateTime _parseCompetencia(String competencia) {
    final parts = competencia.split('-');
    if (parts.length != 2) {
      return DateTime.now();
    }
    final ano = int.tryParse(parts[0]) ?? DateTime.now().year;
    final mes = int.tryParse(parts[1]) ?? DateTime.now().month;
    return DateTime(ano, mes, 1);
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

  DateTime _competenciaInicialCompra(DateTime dataCompra, int diaFechamento) {
    final fechamentoNoMes = _normalizarDiaNoMes(
      dataCompra.year,
      dataCompra.month,
      diaFechamento,
    );
    final dataNormalizada = DateTime(
      dataCompra.year,
      dataCompra.month,
      dataCompra.day,
    );

    if (dataNormalizada.isAfter(fechamentoNoMes)) {
      return DateTime(dataCompra.year, dataCompra.month + 1, 1);
    }

    return DateTime(dataCompra.year, dataCompra.month, 1);
  }

  DateTime _normalizarDiaNoMes(int ano, int mes, int dia) {
    final ultimoDiaMes = DateTime(ano, mes + 1, 0).day;
    final diaNormalizado = dia > ultimoDiaMes ? ultimoDiaMes : dia;
    return DateTime(ano, mes, diaNormalizado);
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
