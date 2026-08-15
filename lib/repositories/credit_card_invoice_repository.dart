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
      DatabaseHelper.instance.notifyChange();
      return invoice.copyWith(id: id);
    }

    final merged = atual.copyWith(
      valorTotal: invoice.valorTotal,
      valorPago: invoice.valorPago,
      valorRolado: invoice.valorRolado,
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
    DatabaseHelper.instance.notifyChange();

    return merged;
  }

  Future<List<CreditCardInstallmentModel>> buscarParcelasPorCompra({
    required int cartaoId,
    required String descricaoCompra,
    required int quantidade,
    required String competenciaInicial,
    required double valorTotal,
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    final rows = await db.query(
      'credit_card_installments',
      where: 'cartaoId = ? AND descricaoCompra = ? AND quantidade = ?',
      whereArgs: [cartaoId, descricaoCompra, quantidade],
      orderBy: 'id ASC',
    );
    final all = rows.map(CreditCardInstallmentModel.fromMap).toList();
    if (all.isEmpty) return [];

    final groups = <List<CreditCardInstallmentModel>>[];
    List<CreditCardInstallmentModel>? current;
    for (final parcela in all) {
      if (parcela.numero == 1) {
        current = [parcela];
        groups.add(current);
      } else if (current != null && parcela.numero == current.length + 1) {
        current.add(parcela);
      }
    }

    final matching = groups.where((group) {
      if (group.length != quantidade) return false;
      if (group.first.competencia != competenciaInicial) return false;
      final sum = group.fold<double>(0, (total, p) => total + p.valor);
      return (sum - valorTotal).abs() < 0.01;
    }).toList();

    if (matching.isEmpty) return [];
    return matching.last;
  }

  Future<void> decrementarValorFatura(
    int cardId,
    String competencia,
    double valor, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    final atual = await buscarPorCartaoECompetencia(
      cardId,
      competencia,
      executor: db,
    );
    if (atual == null || atual.id == null) return;

    final novoValor = (atual.valorTotal - valor)
        .clamp(0, double.infinity)
        .toDouble();
    await db.update(
      'credit_card_invoices',
      {'valorTotal': novoValor},
      where: 'id = ?',
      whereArgs: [atual.id],
    );
    DatabaseHelper.instance.notifyChange();
  }

  Future<void> limparFaturaSeVazia(
    int invoiceId, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    final invoice = await buscarPorId(invoiceId, executor: db);
    if (invoice == null) return;
    if (invoice.valorTotal >= 0.009) return;
    if (invoice.valorPago >= 0.009 || invoice.valorRolado >= 0.009) return;

    final parcelas = await listarParcelasPorFatura(invoiceId, executor: db);
    if (parcelas.isNotEmpty) return;

    await db.delete(
      'credit_card_invoices',
      where: 'id = ?',
      whereArgs: [invoiceId],
    );
    DatabaseHelper.instance.notifyChange();
  }

  Future<void> excluirParcelasPorIds(
    List<int> ids, {
    DatabaseExecutor? executor,
  }) async {
    if (ids.isEmpty) return;
    final db = executor ?? await _databaseHelper.database;
    await db.delete(
      'credit_card_installments',
      where: 'id IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids,
    );
    DatabaseHelper.instance.notifyChange();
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
      {'valorTotal': atual.valorTotal + valor},
      where: 'id = ?',
      whereArgs: [atual.id],
    );
    DatabaseHelper.instance.notifyChange();
  }

  Future<int> inserirParcela(
    CreditCardInstallmentModel installment, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    final id = await db.insert('credit_card_installments', installment.toMap());
    DatabaseHelper.instance.notifyChange();
    return id;
  }

  Future<List<CreditCardInstallmentModel>> listarParcelasPorFatura(
    int invoiceId, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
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
      orderBy: 'vencimento DESC, competencia DESC',
    );
    return rows.map(CreditCardInvoiceModel.fromMap).toList();
  }

  Future<List<CreditCardInvoiceModel>> listarFaturasPendentes({
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    final rows = await db.query(
      'credit_card_invoices',
      where: 'status NOT IN (?, ?, ?)',
      whereArgs: [
        CreditCardInvoiceStatus.paga.dbValue,
        CreditCardInvoiceStatus.rolada.dbValue,
        CreditCardInvoiceStatus.parcelada.dbValue,
      ],
      orderBy: 'vencimento ASC',
    );
    return rows.map(CreditCardInvoiceModel.fromMap).toList();
  }

  Future<CreditCardInvoiceModel?> buscarPorId(
    int id, {
    DatabaseExecutor? executor,
  }) async {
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

  Future<void> atualizarFatura(
    CreditCardInvoiceModel invoice, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    await db.update(
      'credit_card_invoices',
      invoice.toMap(),
      where: 'id = ?',
      whereArgs: [invoice.id],
    );
  }

  Future<void> registrarPagamento({
    required int invoiceId,
    required double valorPago,
    required String contaOrigem,
    required String dataPagamento,
    required CreditCardInvoiceStatus novoStatus,
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    final invoice = await buscarPorId(invoiceId, executor: db);
    if (invoice == null) return;

    await db.update(
      'credit_card_invoices',
      {
        'valorPago': valorPago,
        'status': novoStatus.dbValue,
        'contaOrigemPagamento': contaOrigem,
        'dataPagamento': dataPagamento,
      },
      where: 'id = ?',
      whereArgs: [invoiceId],
    );

    if (novoStatus == CreditCardInvoiceStatus.paga) {
      await db.update(
        'credit_card_installments',
        {'status': CreditCardInstallmentStatus.paga.dbValue},
        where: 'invoiceId = ?',
        whereArgs: [invoiceId],
      );
    }
  }

  Future<void> marcarFaturaComoPaga(
    int invoiceId, {
    required String contaOrigem,
    required String dataPagamento,
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    final invoice = await buscarPorId(invoiceId, executor: db);
    if (invoice == null) return;

    await registrarPagamento(
      invoiceId: invoiceId,
      valorPago: invoice.valorTotal,
      contaOrigem: contaOrigem,
      dataPagamento: dataPagamento,
      novoStatus: CreditCardInvoiceStatus.paga,
      executor: db,
    );
  }

  Future<void> excluirFatura(
    int invoiceId, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    await db.delete(
      'credit_card_installments',
      where: 'invoiceId = ?',
      whereArgs: [invoiceId],
    );
    await db.delete(
      'credit_card_invoices',
      where: 'id = ?',
      whereArgs: [invoiceId],
    );
  }

  Future<double> somarParcelasAbertas(
    int invoiceId, {
    DatabaseExecutor? executor,
  }) async {
    final parcelas = await listarParcelasPorFatura(
      invoiceId,
      executor: executor,
    );
    return parcelas
        .where((p) => p.status == CreditCardInstallmentStatus.aberta)
        .fold<double>(0, (sum, p) => sum + p.valor);
  }

  Future<CreditCardInvoiceModel?> proximaFatura() async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'credit_card_invoices',
      where: 'status NOT IN (?, ?, ?)',
      whereArgs: [
        CreditCardInvoiceStatus.paga.dbValue,
        CreditCardInvoiceStatus.rolada.dbValue,
        CreditCardInvoiceStatus.parcelada.dbValue,
      ],
      orderBy: 'vencimento ASC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CreditCardInvoiceModel.fromMap(rows.first);
  }
}
