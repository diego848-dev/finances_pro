import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/recorrencia_model.dart';
import '../models/transacao_model.dart';
import 'transacao_repository.dart';

class RecorrenciaRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  Future<int> inserir(RecorrenciaModel recorrencia) async {
    final Database db = await _databaseHelper.database;

    return await db.insert(
      'recorrencias',
      recorrencia.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> atualizar(RecorrenciaModel recorrencia) async {
    final Database db = await _databaseHelper.database;

    return await db.update(
      'recorrencias',
      recorrencia.toMap(),
      where: 'id = ?',
      whereArgs: [recorrencia.id],
    );
  }

  Future<int> excluir(int id) async {
    final Database db = await _databaseHelper.database;

    return await db.delete(
      'recorrencias',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<RecorrenciaModel>> listar() async {
    final Database db = await _databaseHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'recorrencias',
      orderBy: 'dia ASC, descricao ASC',
    );

    return maps.map((map) => RecorrenciaModel.fromMap(map)).toList();
  }

  Future<RecorrenciaModel?> buscarPorId(int id) async {
    final Database db = await _databaseHelper.database;

    final result = await db.query(
      'recorrencias',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (result.isEmpty) return null;

    return RecorrenciaModel.fromMap(result.first);
  }

  Future<int> ativar(int id) async {
    final Database db = await _databaseHelper.database;

    return await db.update(
      'recorrencias',
      {'ativo': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> desativar(int id) async {
    final Database db = await _databaseHelper.database;

    return await db.update(
      'recorrencias',
      {'ativo': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<RecorrenciaModel>> listarAtivas() async {
    final Database db = await _databaseHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'recorrencias',
      where: 'ativo = ?',
      whereArgs: [1],
      orderBy: 'dia ASC, descricao ASC',
    );

    return maps.map((map) => RecorrenciaModel.fromMap(map)).toList();
  }

  /// Verifica todas as recorrências ativas e gera transações para o mês atual
  /// quando o dia configurado já tiver ocorrido e ainda não houver geração.
  /// Retorna o número de transações geradas.
  Future<int> processarRecorrencias() async {
    final transacaoRepository = TransacaoRepository();
    final Database db = await _databaseHelper.database;
    final hoje = DateTime.now();
    final mesAtual = '${hoje.year}-${hoje.month.toString().padLeft(2, '0')}';

    final ativas = await listarAtivas();
    int geradas = 0;

    for (final recorrencia in ativas) {
      final id = recorrencia.id;
      if (id == null) continue;

      await db.transaction((txn) async {
        final rows = await txn.query(
          'recorrencias',
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );

        if (rows.isEmpty) return;

        final atual = RecorrenciaModel.fromMap(rows.first);
        if (!atual.ativo) return;

        final ultimoDiaMes = DateTime(hoje.year, hoje.month + 1, 0).day;
        final diaEfetivo = atual.dia > ultimoDiaMes ? ultimoDiaMes : atual.dia;

        if (diaEfetivo > hoje.day) return;
        if (atual.ultimaGeracao == mesAtual) return;

        final existe = await transacaoRepository.existeTransacaoAutomaticaNoMes(
          txn,
          origem: 'recorrencia',
          descricao: atual.descricao,
          categoriaId: atual.categoriaId,
          tipo: atual.tipo,
          mesReferencia: mesAtual,
        );

        if (existe) {
          await txn.update(
            'recorrencias',
            {'ultimaGeracao': mesAtual},
            where: 'id = ?',
            whereArgs: [id],
          );
          return;
        }

        final diaStr = diaEfetivo.toString().padLeft(2, '0');
        final mesStr = hoje.month.toString().padLeft(2, '0');
        final dataTransacao = '${hoje.year}-$mesStr-$diaStr';

        await txn.insert(
          'transacoes',
          TransacaoModel(
            descricao: atual.descricao,
            valor: atual.valor,
            data: dataTransacao,
            categoriaId: atual.categoriaId,
            tipo: atual.tipo,
            origem: 'recorrencia',
            recorrente: true,
          ).toMap(),
        );

        await txn.update(
          'recorrencias',
          {'ultimaGeracao': mesAtual},
          where: 'id = ?',
          whereArgs: [id],
        );

        geradas++;
      });
    }

    return geradas;
  }
}
