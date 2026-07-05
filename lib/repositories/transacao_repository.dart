import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/transacao_model.dart';

class TransacaoRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  Future<void> _ensureOrigemColumn(DatabaseExecutor db) async {
    final columns = await db.rawQuery('PRAGMA table_info(transacoes)');
    final hasOrigem = columns.any((column) => column['name'] == 'origem');

    if (!hasOrigem) {
      await db.execute(
        "ALTER TABLE transacoes ADD COLUMN origem TEXT NOT NULL DEFAULT 'manual'",
      );
    }
  }

  Future<int> inserirTransacao(TransacaoModel transacao) async {
    final Database db = await _databaseHelper.database;
    await _ensureOrigemColumn(db);

    return await db.insert(
      'transacoes',
      transacao.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> atualizarTransacao(TransacaoModel transacao) async {
    final Database db = await _databaseHelper.database;
    await _ensureOrigemColumn(db);

    return await db.update(
      'transacoes',
      transacao.toMap(),
      where: 'id = ?',
      whereArgs: [transacao.id],
    );
  }

  Future<int> excluirTransacao(int id) async {
    final Database db = await _databaseHelper.database;

    return await db.delete(
      'transacoes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<TransacaoModel>> listarTransacoes() async {
    final Database db = await _databaseHelper.database;
    await _ensureOrigemColumn(db);

    final List<Map<String, dynamic>> maps = await db.query(
      'transacoes',
      orderBy: 'data DESC, id DESC',
    );

    return maps.map((map) => TransacaoModel.fromMap(map)).toList();
  }

  Future<TransacaoModel?> buscarPorId(int id) async {
    final Database db = await _databaseHelper.database;
    await _ensureOrigemColumn(db);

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
    await _ensureOrigemColumn(db);

    final List<Map<String, dynamic>> maps = await db.query(
      'transacoes',
      orderBy: 'data DESC, id DESC',
      limit: limite,
    );

    return maps.map((map) => TransacaoModel.fromMap(map)).toList();
  }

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
      where: 'origem = ? AND descricao = ? AND categoriaId = ? AND tipo = ? AND substr(data, 1, 7) = ?',
      whereArgs: [origem, descricao, categoriaId, tipo, mesReferencia],
      limit: 1,
    );

    return result.isNotEmpty;
  }
}
