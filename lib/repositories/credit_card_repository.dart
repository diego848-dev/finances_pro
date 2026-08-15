import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/credit_card_model.dart';

/// Repositorio responsavel por CRUD e atualizacao de limites de cartao.
class CreditCardRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  Future<int> inserir(CreditCardModel card) async {
    final db = await _databaseHelper.database;
    final prepared = card.copyWith(
      limiteUtilizado: card.limiteUtilizado < 0 ? 0 : card.limiteUtilizado,
      dataCriacao: card.dataCriacao.isEmpty
          ? DateTime.now().toIso8601String()
          : card.dataCriacao,
    );
    final id = await db.insert(
      'credit_cards',
      prepared.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    DatabaseHelper.instance.notifyChange();
    return id;
  }

  Future<int> atualizar(CreditCardModel card) async {
    final db = await _databaseHelper.database;
    final prepared = card.copyWith(
      limiteUtilizado: card.limiteUtilizado < 0 ? 0 : card.limiteUtilizado,
    );
    final updated = await db.update(
      'credit_cards',
      prepared.toMap(),
      where: 'id = ?',
      whereArgs: [card.id],
    );
    DatabaseHelper.instance.notifyChange();
    return updated;
  }

  Future<int> excluir(int id) async {
    final db = await _databaseHelper.database;
    final removed = await db.delete(
      'credit_cards',
      where: 'id = ?',
      whereArgs: [id],
    );
    DatabaseHelper.instance.notifyChange();
    return removed;
  }

  Future<List<CreditCardModel>> listar() async {
    final db = await _databaseHelper.database;
    final maps = await db.query(
      'credit_cards',
      orderBy: 'ativo DESC, nome ASC',
    );
    return maps.map(CreditCardModel.fromMap).toList();
  }

  Future<List<CreditCardModel>> listarAtivos() async {
    final db = await _databaseHelper.database;
    final maps = await db.query(
      'credit_cards',
      where: 'ativo = ?',
      whereArgs: [1],
      orderBy: 'nome ASC',
    );
    return maps.map(CreditCardModel.fromMap).toList();
  }

  Future<CreditCardModel?> buscarPorId(
    int id, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    final maps = await db.query(
      'credit_cards',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return CreditCardModel.fromMap(maps.first);
  }

  Future<void> ajustarLimiteUtilizado(
    int cardId,
    double delta, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    final card = await buscarPorId(cardId, executor: db);
    if (card == null) return;

    final novoUtilizado = (card.limiteUtilizado + delta)
        .clamp(0, card.limiteTotal)
        .toDouble();

    await db.update(
      'credit_cards',
      {'limiteUtilizado': novoUtilizado},
      where: 'id = ?',
      whereArgs: [cardId],
    );
    DatabaseHelper.instance.notifyChange();
  }

  Future<Map<String, double>> resumirLimites() async {
    final cards = await listarAtivos();
    var total = 0.0;
    var utilizado = 0.0;
    var disponivel = 0.0;

    for (final card in cards) {
      total += card.limiteTotal;
      utilizado += card.limiteUtilizado;
      disponivel += card.limiteDisponivel;
    }

    return {'total': total, 'utilizado': utilizado, 'disponivel': disponivel};
  }
}
