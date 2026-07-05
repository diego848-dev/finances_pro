import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/transacao_model.dart';

class TransacaoRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  Future<int> inserirTransacao(TransacaoModel transacao) async {
    final Database db = await _databaseHelper.database;

    return await db.insert(
      'transacoes',
      transacao.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> atualizarTransacao(TransacaoModel transacao) async {
    final Database db = await _databaseHelper.database;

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

    final List<Map<String, dynamic>> maps = await db.query(
      'transacoes',
      orderBy: 'data DESC, id DESC',
    );

    return maps.map((map) => TransacaoModel.fromMap(map)).toList();
  }

  Future<TransacaoModel?> buscarPorId(int id) async {
    final Database db = await _databaseHelper.database;

    final result = await db.query(
      'transacoes',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (result.isEmpty) return null;

    return TransacaoModel.fromMap(result.first);
  }
}
