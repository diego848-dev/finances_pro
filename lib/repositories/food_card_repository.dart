import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/food_card_model.dart';

/// Repositorio para CRUD e movimentacao de saldo de vale alimentacao.
class FoodCardRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  Future<int> inserir(FoodCardModel card) async {
    final db = await _databaseHelper.database;
    final prepared = card.copyWith(
      dataCriacao: card.dataCriacao.isEmpty
          ? DateTime.now().toIso8601String()
          : card.dataCriacao,
    );

    final id = await db.insert(
      'food_cards',
      prepared.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    DatabaseHelper.instance.notifyChange();
    return id;
  }

  Future<int> atualizar(FoodCardModel card) async {
    final db = await _databaseHelper.database;
    final updated = await db.update(
      'food_cards',
      card.toMap(),
      where: 'id = ?',
      whereArgs: [card.id],
    );
    DatabaseHelper.instance.notifyChange();
    return updated;
  }

  Future<int> excluir(int id) async {
    final db = await _databaseHelper.database;
    final removed = await db.delete(
      'food_cards',
      where: 'id = ?',
      whereArgs: [id],
    );
    DatabaseHelper.instance.notifyChange();
    return removed;
  }

  Future<List<FoodCardModel>> listar() async {
    final db = await _databaseHelper.database;
    final rows = await db.query('food_cards', orderBy: 'ativo DESC, nome ASC');
    return rows.map(FoodCardModel.fromMap).toList();
  }

  Future<List<FoodCardModel>> listarAtivos() async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      'food_cards',
      where: 'ativo = ?',
      whereArgs: [1],
      orderBy: 'nome ASC',
    );
    return rows.map(FoodCardModel.fromMap).toList();
  }

  Future<FoodCardModel?> buscarPorId(
    int id, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    final rows = await db.query(
      'food_cards',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FoodCardModel.fromMap(rows.first);
  }

  Future<void> alterarSaldo(
    int cardId,
    double delta, {
    bool bloquearNegativo = false,
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    final card = await buscarPorId(cardId, executor: db);
    if (card == null) return;
    final novoSaldo = card.saldoAtual + delta;
    if (bloquearNegativo && novoSaldo < 0) {
      throw StateError('Saldo insuficiente no vale alimentacao.');
    }

    await db.update(
      'food_cards',
      {'saldoAtual': novoSaldo},
      where: 'id = ?',
      whereArgs: [cardId],
    );
    DatabaseHelper.instance.notifyChange();
  }

  Future<void> atualizarUltimaRecargaCompetencia(
    int cardId,
    String competencia, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _databaseHelper.database;
    await db.update(
      'food_cards',
      {'ultimaRecargaCompetencia': competencia},
      where: 'id = ?',
      whereArgs: [cardId],
    );
    DatabaseHelper.instance.notifyChange();
  }
}
