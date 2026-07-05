import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/parcelamento_model.dart';
import '../models/transacao_model.dart';
import 'transacao_repository.dart';

class ParcelamentoRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  Future<int> inserir(ParcelamentoModel parcelamento) async {
    final Database db = await _databaseHelper.database;

    return await db.insert(
      'parcelamentos',
      parcelamento.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> editar(ParcelamentoModel parcelamento) async {
    final Database db = await _databaseHelper.database;

    return await db.update(
      'parcelamentos',
      parcelamento.toMap(),
      where: 'id = ?',
      whereArgs: [parcelamento.id],
    );
  }

  Future<int> excluir(int id) async {
    final Database db = await _databaseHelper.database;

    return await db.delete(
      'parcelamentos',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<ParcelamentoModel>> listar() async {
    final Database db = await _databaseHelper.database;

    final maps = await db.query(
      'parcelamentos',
      orderBy: 'ativo DESC, dia ASC, descricao ASC',
    );

    return maps.map((map) => ParcelamentoModel.fromMap(map)).toList();
  }

  Future<ParcelamentoModel?> buscarPorId(int id) async {
    final Database db = await _databaseHelper.database;

    final result = await db.query(
      'parcelamentos',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (result.isEmpty) return null;
    return ParcelamentoModel.fromMap(result.first);
  }

  Future<int> ativar(int id) async {
    final Database db = await _databaseHelper.database;

    return await db.update(
      'parcelamentos',
      {'ativo': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> desativar(int id) async {
    final Database db = await _databaseHelper.database;

    return await db.update(
      'parcelamentos',
      {'ativo': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<ParcelamentoModel>> listarAtivos() async {
    final Database db = await _databaseHelper.database;

    final maps = await db.query(
      'parcelamentos',
      where: 'ativo = ?',
      whereArgs: [1],
      orderBy: 'dia ASC, descricao ASC',
    );

    return maps.map((map) => ParcelamentoModel.fromMap(map)).toList();
  }

  /// Gera uma parcela mensal quando necessário, sem duplicidade.
  /// Retorna o número de transações geradas.
  Future<int> processarParcelamentos() async {
    final transacaoRepository = TransacaoRepository();
    final Database db = await _databaseHelper.database;
    final hoje = DateTime.now();
    final mesAtual = '${hoje.year}-${hoje.month.toString().padLeft(2, '0')}';
    final ativos = await listarAtivos();
    int geradas = 0;

    for (final parcelamento in ativos) {
      final id = parcelamento.id;
      if (id == null) continue;

      await db.transaction((txn) async {
        final rows = await txn.query(
          'parcelamentos',
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );

        if (rows.isEmpty) return;

        final atual = ParcelamentoModel.fromMap(rows.first);
        if (!atual.ativo) return;

        if (atual.parcelaAtual > atual.quantidadeParcelas) {
          await txn.update(
            'parcelamentos',
            {'ativo': 0},
            where: 'id = ?',
            whereArgs: [id],
          );
          return;
        }

        final ultimoDiaMes = DateTime(hoje.year, hoje.month + 1, 0).day;
        final diaEfetivo = atual.dia > ultimoDiaMes ? ultimoDiaMes : atual.dia;

        if (diaEfetivo > hoje.day) return;
        if (atual.ultimaGeracao == mesAtual) return;

        final existe = await transacaoRepository.existeTransacaoAutomaticaNoMes(
          txn,
          origem: 'parcelamento',
          descricao: atual.descricao,
          categoriaId: atual.categoriaId,
          tipo: atual.tipo,
          mesReferencia: mesAtual,
        );

        if (existe) {
          final novaParcelaAtual = atual.parcelaAtual + 1;
          await txn.update(
            'parcelamentos',
            {
              'parcelaAtual': novaParcelaAtual,
              'ultimaGeracao': mesAtual,
              'ativo': novaParcelaAtual > atual.quantidadeParcelas ? 0 : 1,
            },
            where: 'id = ?',
            whereArgs: [id],
          );
          return;
        }

        final diaStr = diaEfetivo.toString().padLeft(2, '0');
        final mesStr = hoje.month.toString().padLeft(2, '0');
        final dataTransacao = '${hoje.year}-$mesStr-$diaStr';
        final novaParcelaAtual = atual.parcelaAtual + 1;

        await txn.insert(
          'transacoes',
          TransacaoModel(
            descricao: atual.descricao,
            valor: atual.valorParcela,
            data: dataTransacao,
            categoriaId: atual.categoriaId,
            tipo: atual.tipo,
            origem: 'parcelamento',
            recorrente: true,
          ).toMap(),
        );

        await txn.update(
          'parcelamentos',
          {
            'parcelaAtual': novaParcelaAtual,
            'ultimaGeracao': mesAtual,
            'ativo': novaParcelaAtual > atual.quantidadeParcelas ? 0 : 1,
          },
          where: 'id = ?',
          whereArgs: [id],
        );

        geradas++;
      });
    }

    return geradas;
  }
}
