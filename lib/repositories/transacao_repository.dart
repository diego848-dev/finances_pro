import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/transacao_model.dart';

class TransacaoRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  Future<void> _ensureColumns(DatabaseExecutor db) async {
    final columns = await db.rawQuery('PRAGMA table_info(transacoes)');
    final hasOrigem = columns.any((column) => column['name'] == 'origem');
    final hasFormaPagamento = columns.any(
      (column) => column['name'] == 'formaPagamento',
    );
    final hasCartaoCreditoId = columns.any(
      (column) => column['name'] == 'cartaoCreditoId',
    );
    final hasFoodCardId = columns.any(
      (column) => column['name'] == 'foodCardId',
    );
    final hasQuantidadeParcelas = columns.any(
      (column) => column['name'] == 'quantidadeParcelas',
    );
    final hasLancado = columns.any((column) => column['name'] == 'lancado');

    if (!hasOrigem) {
      await db.execute(
        "ALTER TABLE transacoes ADD COLUMN origem TEXT NOT NULL DEFAULT 'manual'",
      );
    }

    if (!hasFormaPagamento) {
      await db.execute(
        "ALTER TABLE transacoes ADD COLUMN formaPagamento TEXT NOT NULL DEFAULT 'pix'",
      );
    }

    if (!hasCartaoCreditoId) {
      await db.execute(
        'ALTER TABLE transacoes ADD COLUMN cartaoCreditoId INTEGER',
      );
    }

    if (!hasFoodCardId) {
      await db.execute('ALTER TABLE transacoes ADD COLUMN foodCardId INTEGER');
    }

    if (!hasQuantidadeParcelas) {
      await db.execute(
        'ALTER TABLE transacoes ADD COLUMN quantidadeParcelas INTEGER NOT NULL DEFAULT 1',
      );
    }

    if (!hasLancado) {
      await db.execute(
        'ALTER TABLE transacoes ADD COLUMN lancado INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  // ==================== MÉTODOS COM EXECUTOR (para transações) ====================

  Future<int> inserirTransacaoComExecutor(
    DatabaseExecutor executor,
    TransacaoModel transacao,
  ) async {
    await _ensureColumns(executor);
    return executor.insert(
      'transacoes',
      transacao.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> atualizarTransacaoComExecutor(
    DatabaseExecutor executor,
    TransacaoModel transacao,
  ) async {
    await _ensureColumns(executor);
    return executor.update(
      'transacoes',
      transacao.toMap(),
      where: 'id = ?',
      whereArgs: [transacao.id],
    );
  }

  /// ✅ NOVO MÉTODO - Essencial para o ViewModel
  Future<int> excluirTransacaoComExecutor(
    DatabaseExecutor executor,
    int id,
  ) async {
    await _ensureColumns(executor);
    return executor.delete('transacoes', where: 'id = ?', whereArgs: [id]);
  }

  // ==================== MÉTODOS ANTIGOS (mantidos por compatibilidade) ====================

  Future<int> inserirTransacao(TransacaoModel transacao) async {
    final Database db = await _databaseHelper.database;
    await _ensureColumns(db);
    final id = await db.insert(
      'transacoes',
      transacao.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    DatabaseHelper.instance.notifyChange();
    return id;
  }

  Future<int> atualizarTransacao(TransacaoModel transacao) async {
    final Database db = await _databaseHelper.database;
    await _ensureColumns(db);
    final updated = await db.update(
      'transacoes',
      transacao.toMap(),
      where: 'id = ?',
      whereArgs: [transacao.id],
    );
    DatabaseHelper.instance.notifyChange();
    return updated;
  }

  Future<int> excluirTransacao(int id) async {
    final Database db = await _databaseHelper.database;
    await _ensureColumns(db); // ← adicionado
    final removed = await db.delete(
      'transacoes',
      where: 'id = ?',
      whereArgs: [id],
    );
    DatabaseHelper.instance.notifyChange();
    return removed;
  }

  // ==================== CONSULTAS ====================

  Future<List<TransacaoModel>> listarTransacoes() async {
    final Database db = await _databaseHelper.database;
    await _ensureColumns(db);

    final List<Map<String, dynamic>> maps = await db.query(
      'transacoes',
      orderBy: 'data DESC, id DESC',
    );

    return maps.map((map) => TransacaoModel.fromMap(map)).toList();
  }

  Future<TransacaoModel?> buscarPorId(int id) async {
    final Database db = await _databaseHelper.database;
    await _ensureColumns(db);

    final result = await db.query(
      'transacoes',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (result.isEmpty) return null;
    return TransacaoModel.fromMap(result.first);
  }

  Future<List<TransacaoModel>> listarUltimos(int limite) async {
    final Database db = await _databaseHelper.database;
    await _ensureColumns(db);

    final List<Map<String, dynamic>> maps = await db.query(
      'transacoes',
      orderBy: 'data DESC, id DESC',
      limit: limite,
    );

    return maps.map((map) => TransacaoModel.fromMap(map)).toList();
  }

  Future<List<TransacaoModel>> listarContasAPagar() async {
    final Database db = await _databaseHelper.database;
    await _ensureColumns(db);

    final hojeStr = DateTime.now().toIso8601String().substring(0, 10);

    final List<Map<String, dynamic>> maps = await db.query(
      'transacoes',
      where: '''
        tipo = 'Despesa' 
        AND cartaoCreditoId IS NULL 
        AND foodCardId IS NULL 
        AND pago = 0 
        AND lancado = 0 
        AND data >= ?
      ''',
      whereArgs: [hojeStr],
      orderBy: 'data ASC',
    );

    return maps.map((map) => TransacaoModel.fromMap(map)).toList();
  }

  Future<List<TransacaoModel>> listarContasVencidas() async {
    final Database db = await _databaseHelper.database;
    await _ensureColumns(db);

    final hojeStr = DateTime.now().toIso8601String().substring(0, 10);

    final List<Map<String, dynamic>> maps = await db.query(
      'transacoes',
      where: '''
        tipo = 'Despesa' 
        AND cartaoCreditoId IS NULL 
        AND foodCardId IS NULL 
        AND pago = 0 
        AND lancado = 0 
        AND data < ?
      ''',
      whereArgs: [hojeStr],
      orderBy: 'data ASC',
    );

    return maps.map((map) => TransacaoModel.fromMap(map)).toList();
  }

  // ==================== MÉTODOS AUXILIARES ====================

  Future<bool> existeTransacaoAutomaticaNoMes(
    DatabaseExecutor executor, {
    required String origem,
    required String descricao,
    required int categoriaId,
    required String tipo,
    required String mesReferencia,
  }) async {
    final result = await executor.query(
      'transacoes',
      columns: const ['id'],
      where:
          'origem = ? AND descricao = ? AND categoriaId = ? AND tipo = ? AND substr(data, 1, 7) = ?',
      whereArgs: [origem, descricao, categoriaId, tipo, mesReferencia],
      limit: 1,
    );

    return result.isNotEmpty;
  }

  Future<bool> existeTransacaoAutomaticaNaData(
    DatabaseExecutor executor, {
    required String origem,
    required String descricao,
    required int categoriaId,
    required String tipo,
    required String dataReferencia,
    double? valor,
  }) async {
    final whereClauses = <String>[
      'origem = ?',
      'descricao = ?',
      'categoriaId = ?',
      'tipo = ?',
      'data = ?',
    ];
    final whereArgs = <Object?>[
      origem,
      descricao,
      categoriaId,
      tipo,
      dataReferencia,
    ];

    if (valor != null) {
      whereClauses.add('valor = ?');
      whereArgs.add(valor);
    }

    final result = await executor.query(
      'transacoes',
      columns: const ['id'],
      where: whereClauses.join(' AND '),
      whereArgs: whereArgs,
      limit: 1,
    );

    return result.isNotEmpty;
  }

  Future<bool> existeLancamentoAutomaticoNaData({
    required String descricao,
    required int categoriaId,
    required String tipo,
    required String dataReferencia,
  }) async {
    final db = await _databaseHelper.database;
    await _ensureColumns(db);

    final result = await db.query(
      'transacoes',
      columns: const ['id'],
      where:
          'origem = ? AND descricao = ? AND categoriaId = ? AND tipo = ? AND data = ?',
      whereArgs: [
        'automatico_vencimento',
        descricao,
        categoriaId,
        tipo,
        dataReferencia,
      ],
      limit: 1,
    );

    return result.isNotEmpty;
  }

  Future<bool> existeLancamentoAutomaticoNaDataComExecutor({
    required DatabaseExecutor executor,
    required String descricao,
    required int categoriaId,
    required String tipo,
    required String dataReferencia,
  }) async {
    final result = await executor.query(
      'transacoes',
      columns: const ['id'],
      where:
          'origem = ? AND descricao = ? AND categoriaId = ? AND tipo = ? AND data = ?',
      whereArgs: [
        'automatico_vencimento',
        descricao,
        categoriaId,
        tipo,
        dataReferencia,
      ],
      limit: 1,
    );

    return result.isNotEmpty;
  }

  Future<List<TransacaoModel>> listarTransacoesComExecutor(
    DatabaseExecutor executor,
  ) async {
    await _ensureColumns(executor);

    final List<Map<String, dynamic>> maps = await executor.query(
      'transacoes',
      orderBy: 'data DESC, id DESC',
    );

    return maps.map((map) => TransacaoModel.fromMap(map)).toList();
  }

  DatabaseHelper get databaseHelper => _databaseHelper;
}
