import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/credit_card_installment_model.dart';
import '../models/credit_card_invoice_model.dart';

/// Repositorio para faturas, compras e parcelas do cartao.
class CreditCardInvoiceRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  Future<CreditCardInvoiceModel?> buscarPorCartaoECompetencia(
    int cardId,
    String competencia, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    final rows = await db.query(
      'credit_card_invoices',
      where: 'cartaoId = ? AND competencia = ?',
      whereArgs: [cardId, competencia],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CreditCardInvoiceModel.fromMap(rows.first);
  }

  Future<CreditCardInvoiceModel> criarOuAtualizarFatura(
    CreditCardInvoiceModel invoice, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    final atual = await buscarPorCartaoECompetencia(
      invoice.cartaoId,
      invoice.competencia,
      executor: db,
    );

    if (atual == null) {
      final id = await db.insert('credit_card_invoices', invoice.toMap());
      return invoice.copyWith(id: id);
    }

    final merged = atual.copyWith(
      valorTotal: invoice.valorTotal,
      fechamento: invoice.fechamento,
      vencimento: invoice.vencimento,
      status: invoice.status,
      dataPagamento: invoice.dataPagamento,
      contaOrigemPagamento: invoice.contaOrigemPagamento,
    );

    await db.update(
      'credit_card_invoices',
      merged.toMap(),
      where: 'id = ?',
      whereArgs: [atual.id],
    );

    return merged;
  }

  Future<void> incrementarValorFatura(
    int cardId,
    String competencia,
    double valor, {
    required String fechamento,
    required String vencimento,
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    final atual = await buscarPorCartaoECompetencia(
      cardId,
      competencia,
      executor: db,
    );

    if (atual == null) {
      await criarOuAtualizarFatura(
        CreditCardInvoiceModel(
          cartaoId: cardId,
          competencia: competencia,
          fechamento: fechamento,
          vencimento: vencimento,
          valorTotal: valor,
        ),
        executor: db,
      );
      return;
    }

    await db.update(
      'credit_card_invoices',
      {
        'valorTotal': atual.valorTotal + valor,
      },
      where: 'id = ?',
      whereArgs: [atual.id],
    );
  }

  Future<int> inserirParcela(
    CreditCardInstallmentModel installment, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    return db.insert('credit_card_installments', installment.toMap());
  }

  Future<List<CreditCardInstallmentModel>> listarParcelasPorFatura(int invoiceId) async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'credit_card_installments',
      where: 'invoiceId = ?',
      whereArgs: [invoiceId],
      orderBy: 'numero ASC, id ASC',
    );
    return rows.map(CreditCardInstallmentModel.fromMap).toList();
  }

  Future<List<CreditCardInvoiceModel>> listarFaturas() async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'credit_card_invoices',
      orderBy: 'status ASC, vencimento ASC',
    );
    return rows.map(CreditCardInvoiceModel.fromMap).toList();
  }

  Future<CreditCardInvoiceModel?> buscarPorId(int id, {DatabaseExecutor? executor}) async {
    final db = executor ?? await _databaseHelper.database;
    final rows = await db.query(
      'credit_card_invoices',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CreditCardInvoiceModel.fromMap(rows.first);
  }

  Future<void> marcarFaturaComoPaga(
    int invoiceId, {
    required String contaOrigem,
    required String dataPagamento,
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    await db.update(
      'credit_card_invoices',
      {
        'status': CreditCardInvoiceStatus.paga.dbValue,
        'contaOrigemPagamento': contaOrigem,
        'dataPagamento': dataPagamento,
      },
      where: 'id = ?',
      whereArgs: [invoiceId],
    );

    await db.update(
      'credit_card_installments',
      {'status': CreditCardInstallmentStatus.paga.dbValue},
      where: 'invoiceId = ?',
      whereArgs: [invoiceId],
    );
  }

  Future<CreditCardInvoiceModel?> proximaFatura() async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'credit_card_invoices',
      where: 'status != ?',
      whereArgs: [CreditCardInvoiceStatus.paga.dbValue],
      orderBy: 'vencimento ASC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CreditCardInvoiceModel.fromMap(rows.first);
  }
}
