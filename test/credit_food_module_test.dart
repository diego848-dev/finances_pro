import 'package:finances_pro/core/database/database_helper.dart';
import 'package:finances_pro/core/services/credit_card_service.dart';
import 'package:finances_pro/core/services/food_card_service.dart';
import 'package:finances_pro/models/credit_card_invoice_model.dart';
import 'package:finances_pro/models/credit_card_model.dart';
import 'package:finances_pro/models/food_card_model.dart';
import 'package:finances_pro/repositories/credit_card_invoice_repository.dart';
import 'package:finances_pro/repositories/credit_card_repository.dart';
import 'package:finances_pro/repositories/food_card_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final cardRepository = CreditCardRepository();
  final invoiceRepository = CreditCardInvoiceRepository();
  final creditService = CreditCardService();
  final foodRepository = FoodCardRepository();
  final foodService = FoodCardService();

  Future<void> resetDb() async {
    final db = await DatabaseHelper.instance.database;
    await db.execute('DELETE FROM credit_card_installments');
    await db.execute('DELETE FROM credit_card_invoices');
    await db.execute('DELETE FROM credit_cards');
    await db.execute('DELETE FROM food_cards');
    await db.execute('DELETE FROM transacoes');
  }

  setUp(() async {
    await resetDb();
  });

  test('calculo do limite disponivel', () {
    const card = CreditCardModel(
      nome: 'Cartao Teste',
      banco: 'Banco',
      bandeira: 'Visa',
      cor: '#123456',
      limiteTotal: 5000,
      limiteUtilizado: 1800,
      diaFechamento: 10,
      diaVencimento: 20,
      dataCriacao: '2026-01-01',
    );

    expect(card.limiteDisponivel, 3200);
  });

  test('exclusao de compra restaura limite e fatura', () async {
    final cardId = await cardRepository.inserir(
      CreditCardModel(
        nome: 'Reversao',
        banco: 'Banco',
        bandeira: 'Visa',
        cor: '#ABCDEF',
        limiteTotal: 1000,
        limiteUtilizado: 0,
        diaFechamento: 5,
        diaVencimento: 15,
        dataCriacao: DateTime.now().toIso8601String(),
      ),
    );

    await creditService.registrarCompra(
      cartaoId: cardId,
      descricao: 'Supermercado',
      dataCompra: DateTime(2026, 7, 6),
      valorTotal: 100,
      quantidadeParcelas: 1,
    );

    var card = await cardRepository.buscarPorId(cardId);
    expect(card!.limiteUtilizado, 100);

    var invoice = await invoiceRepository.proximaFatura();
    expect(invoice!.valorTotal, 100);

    await creditService.reverterCompra(
      cartaoId: cardId,
      descricao: 'Supermercado',
      dataCompra: DateTime(2026, 7, 6),
      valorTotal: 100,
      quantidadeParcelas: 1,
    );

    card = await cardRepository.buscarPorId(cardId);
    expect(card!.limiteUtilizado, 0);
    expect(card.limiteDisponivel, 1000);

    invoice = await invoiceRepository.buscarPorId(invoice.id!);
    expect(invoice, isNull);
  });

  test('compra a vista gera uma parcela e atualiza limite', () async {
    final cardId = await cardRepository.inserir(
      CreditCardModel(
        nome: 'Nubank',
        banco: 'Nubank',
        bandeira: 'Master',
        cor: '#7F3DFF',
        limiteTotal: 3000,
        limiteUtilizado: 0,
        diaFechamento: 5,
        diaVencimento: 15,
        dataCriacao: DateTime.now().toIso8601String(),
      ),
    );

    final result = await creditService.registrarCompra(
      cartaoId: cardId,
      descricao: 'Mercado',
      dataCompra: DateTime(2026, 7, 6),
      valorTotal: 250,
      quantidadeParcelas: 1,
    );

    final card = await cardRepository.buscarPorId(cardId);
    expect(card, isNotNull);
    expect(card!.limiteUtilizado, 250);
    expect(result.installments.length, 1);
  });

  test('compra parcelada reduz limite total imediatamente', () async {
    final cardId = await cardRepository.inserir(
      CreditCardModel(
        nome: 'Inter',
        banco: 'Inter',
        bandeira: 'Visa',
        cor: '#000000',
        limiteTotal: 5000,
        limiteUtilizado: 0,
        diaFechamento: 8,
        diaVencimento: 18,
        dataCriacao: DateTime.now().toIso8601String(),
      ),
    );

    await creditService.registrarCompra(
      cartaoId: cardId,
      descricao: 'Notebook',
      dataCompra: DateTime(2026, 7, 6),
      valorTotal: 1800,
      quantidadeParcelas: 6,
    );

    final card = await cardRepository.buscarPorId(cardId);
    expect(card, isNotNull);
    expect(card!.limiteUtilizado, 1800);
    expect(card.limiteDisponivel, 3200);
  });

  test('geracao automatica de parcelas', () async {
    final cardId = await cardRepository.inserir(
      CreditCardModel(
        nome: 'XP',
        banco: 'XP',
        bandeira: 'Visa',
        cor: '#222222',
        limiteTotal: 4000,
        limiteUtilizado: 0,
        diaFechamento: 7,
        diaVencimento: 17,
        dataCriacao: DateTime.now().toIso8601String(),
      ),
    );

    final result = await creditService.registrarCompra(
      cartaoId: cardId,
      descricao: 'Celular',
      dataCompra: DateTime(2026, 7, 6),
      valorTotal: 1200,
      quantidadeParcelas: 4,
    );

    expect(result.installments.length, 4);
    expect(result.installments.first.numero, 1);
    expect(result.installments.last.numero, 4);
  });

  test('geracao automatica de faturas por competencia', () async {
    final cardId = await cardRepository.inserir(
      CreditCardModel(
        nome: 'C6',
        banco: 'C6',
        bandeira: 'Master',
        cor: '#333333',
        limiteTotal: 6000,
        limiteUtilizado: 0,
        diaFechamento: 12,
        diaVencimento: 22,
        dataCriacao: DateTime.now().toIso8601String(),
      ),
    );

    await creditService.registrarCompra(
      cartaoId: cardId,
      descricao: 'Viagem',
      dataCompra: DateTime(2026, 7, 6),
      valorTotal: 2000,
      quantidadeParcelas: 5,
    );

    final invoices = await invoiceRepository.listarFaturas();
    expect(invoices.length, 5);
  });

  test('compra apos fechamento entra na competencia seguinte', () async {
    final cardId = await cardRepository.inserir(
      CreditCardModel(
        nome: 'Fechamento',
        banco: 'Banco',
        bandeira: 'Visa',
        cor: '#123123',
        limiteTotal: 4000,
        limiteUtilizado: 0,
        diaFechamento: 5,
        diaVencimento: 15,
        dataCriacao: DateTime.now().toIso8601String(),
      ),
    );

    await creditService.registrarCompra(
      cartaoId: cardId,
      descricao: 'Compra apos fechamento',
      dataCompra: DateTime(2026, 7, 6),
      valorTotal: 300,
      quantidadeParcelas: 1,
    );

    final invoiceAtual = await invoiceRepository.buscarPorCartaoECompetencia(
      cardId,
      '2026-07',
    );
    final proximaInvoice = await invoiceRepository.buscarPorCartaoECompetencia(
      cardId,
      '2026-08',
    );

    expect(invoiceAtual, isNull);
    expect(proximaInvoice, isNotNull);
    expect(proximaInvoice!.valorTotal, 300);
  });

  test('pagamento total da fatura libera limite correspondente', () async {
    final cardId = await cardRepository.inserir(
      CreditCardModel(
        nome: 'Santander',
        banco: 'Santander',
        bandeira: 'Visa',
        cor: '#CC0000',
        limiteTotal: 5000,
        limiteUtilizado: 0,
        diaFechamento: 9,
        diaVencimento: 19,
        dataCriacao: DateTime.now().toIso8601String(),
      ),
    );

    await creditService.registrarCompra(
      cartaoId: cardId,
      descricao: 'Compra',
      dataCompra: DateTime(2026, 7, 6),
      valorTotal: 800,
      quantidadeParcelas: 1,
    );

    final invoice = await invoiceRepository.proximaFatura();
    expect(invoice, isNotNull);

    await creditService.pagarFatura(
      invoiceId: invoice!.id!,
      contaOrigem: 'pix',
      dataPagamento: DateTime(2026, 7, 7),
    );

    final paidInvoice = await invoiceRepository.buscarPorId(invoice.id!);
    final card = await cardRepository.buscarPorId(cardId);

    expect(paidInvoice!.status, CreditCardInvoiceStatus.paga);
    expect(paidInvoice.valorPago, 800);
    expect(card!.limiteUtilizado, 0);
  });

  test('pagamento parcial mantem saldo devedor', () async {
    final cardId = await cardRepository.inserir(
      CreditCardModel(
        nome: 'Itau',
        banco: 'Itau',
        bandeira: 'Visa',
        cor: '#FF6600',
        limiteTotal: 5000,
        limiteUtilizado: 0,
        diaFechamento: 5,
        diaVencimento: 15,
        dataCriacao: DateTime.now().toIso8601String(),
      ),
    );

    await creditService.registrarCompra(
      cartaoId: cardId,
      descricao: 'Compra',
      dataCompra: DateTime(2026, 7, 6),
      valorTotal: 1000,
      quantidadeParcelas: 1,
    );

    final invoice = await invoiceRepository.proximaFatura();
    expect(invoice, isNotNull);

    await creditService.pagarFatura(
      invoiceId: invoice!.id!,
      contaOrigem: 'pix',
      dataPagamento: DateTime(2026, 7, 10),
      valor: 400,
    );

    final atualizada = await invoiceRepository.buscarPorId(invoice.id!);
    final card = await cardRepository.buscarPorId(cardId);

    expect(atualizada!.status, CreditCardInvoiceStatus.parcialmentePaga);
    expect(atualizada.valorPago, 400);
    expect(atualizada.saldoDevedor, 600);
    expect(card!.limiteUtilizado, 600);
  });

  test('fatura vencida rola saldo para o proximo mes', () async {
    final cardId = await cardRepository.inserir(
      CreditCardModel(
        nome: 'Bradesco',
        banco: 'Bradesco',
        bandeira: 'Visa',
        cor: '#AA0000',
        limiteTotal: 5000,
        limiteUtilizado: 0,
        diaFechamento: 5,
        diaVencimento: 10,
        dataCriacao: DateTime.now().toIso8601String(),
      ),
    );

    await creditService.registrarCompra(
      cartaoId: cardId,
      descricao: 'Compra',
      dataCompra: DateTime(2026, 5, 6),
      valorTotal: 900,
      quantidadeParcelas: 1,
    );

    final invoice = await invoiceRepository.proximaFatura();
    expect(invoice, isNotNull);

    final processadas = await creditService.processarFaturasVencidas(
      referencia: DateTime(2026, 7, 12),
    );

    expect(processadas, 1);

    final atualizada = await invoiceRepository.buscarPorId(invoice!.id!);
    expect(atualizada!.status, CreditCardInvoiceStatus.rolada);
    expect(atualizada.valorRolado, 900);
    expect(atualizada.saldoDevedor, 0);

    final proxima = await invoiceRepository.buscarPorCartaoECompetencia(
      cardId,
      '2026-07',
    );
    expect(proxima, isNotNull);
    expect(proxima!.valorTotal, 900);
  });

  test('parcelamento do saldo distribui valor com juros', () async {
    final cardId = await cardRepository.inserir(
      CreditCardModel(
        nome: 'PicPay',
        banco: 'PicPay',
        bandeira: 'Master',
        cor: '#00AA55',
        limiteTotal: 5000,
        limiteUtilizado: 0,
        diaFechamento: 3,
        diaVencimento: 13,
        dataCriacao: DateTime.now().toIso8601String(),
      ),
    );

    await creditService.registrarCompra(
      cartaoId: cardId,
      descricao: 'Compra',
      dataCompra: DateTime(2026, 7, 6),
      valorTotal: 600,
      quantidadeParcelas: 1,
    );

    final invoice = await invoiceRepository.proximaFatura();
    expect(invoice, isNotNull);

    await creditService.parcelarSaldoDevedor(
      invoiceId: invoice!.id!,
      quantidadeParcelas: 3,
      taxaJurosMensal: 2,
    );

    final atualizada = await invoiceRepository.buscarPorId(invoice.id!);
    expect(atualizada!.status, CreditCardInvoiceStatus.parcelada);
    expect(atualizada.saldoDevedor, 0);

    final faturas = await invoiceRepository.listarFaturas();
    expect(faturas.length, greaterThan(1));
  });

  test('criacao manual de fatura', () async {
    final cardId = await cardRepository.inserir(
      CreditCardModel(
        nome: 'Manual',
        banco: 'Banco',
        bandeira: 'Visa',
        cor: '#111111',
        limiteTotal: 3000,
        limiteUtilizado: 0,
        diaFechamento: 8,
        diaVencimento: 18,
        dataCriacao: DateTime.now().toIso8601String(),
      ),
    );

    final fatura = await creditService.criarFaturaManual(
      cartaoId: cardId,
      competencia: '2026-08',
      vencimento: DateTime(2026, 8, 18),
      valorInicial: 150,
    );

    expect(fatura.competencia, '2026-08');
    expect(fatura.valorTotal, 150);
    expect(fatura.vencimento, '2026-08-18');
  });

  test('recarga automatica do vale alimentacao', () async {
    final cardId = await foodRepository.inserir(
      FoodCardModel(
        nome: 'VA Empresa',
        operadora: 'Alelo',
        saldoAtual: 300,
        saldoInicial: 300,
        valorRecarga: 500,
        diaRecarga: 5,
        recorrente: true,
        ativo: true,
        dataCriacao: DateTime.now().toIso8601String(),
      ),
    );

    final recargas = await foodService.processarRecargasRecorrentes(
      referencia: DateTime(2026, 7, 6),
    );

    final card = await foodRepository.buscarPorId(cardId);
    expect(recargas, 1);
    expect(card!.saldoAtual, 800);
  });

  test('desconto de saldo do vale alimentacao', () async {
    final cardId = await foodRepository.inserir(
      FoodCardModel(
        nome: 'VA',
        operadora: 'Flash',
        saldoAtual: 200,
        saldoInicial: 200,
        valorRecarga: 300,
        diaRecarga: 10,
        recorrente: false,
        ativo: true,
        dataCriacao: DateTime.now().toIso8601String(),
      ),
    );

    await foodService.descontarSaldo(foodCardId: cardId, valor: 80);
    final card = await foodRepository.buscarPorId(cardId);
    expect(card!.saldoAtual, 120);

    expect(
      () => foodService.descontarSaldo(foodCardId: cardId, valor: 500),
      throwsA(isA<StateError>()),
    );
  });
}
