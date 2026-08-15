import 'package:sqflite/sqflite.dart';
import '../core/database/database_helper.dart';
import '../models/comunicacao_model.dart';

class ComunicacaoRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  /// Salva uma comunicação no banco
  Future<int> salvar(ComunicacaoModel comunicacao) async {
    final db = await _databaseHelper.database;

    // Verifica se já existe comunicação do mesmo dia
    final existente = await db.query(
      'comunicacoes',
      where: 'data = ?',
      whereArgs: [comunicacao.data.toIso8601String().split('T')[0]],
      limit: 1,
    );

    if (existente.isNotEmpty) {
      // Atualiza a existente
      final updated = await db.update(
        'comunicacoes',
        {
          'visualizada': comunicacao.visualizada ? 1 : 0,
          'confirmada': comunicacao.confirmada ? 1 : 0,
          'lembrarDepois': comunicacao.lembrarDepois?.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [existente.first['id']],
      );
      DatabaseHelper.instance.notifyChange();
      return updated;
    }

    // Insere nova
    final id = await db.insert('comunicacoes', {
      'data': comunicacao.data.toIso8601String().split('T')[0],
      'visualizada': comunicacao.visualizada ? 1 : 0,
      'confirmada': comunicacao.confirmada ? 1 : 0,
      'lembrarDepois': comunicacao.lembrarDepois?.toIso8601String(),
    });
    DatabaseHelper.instance.notifyChange();
    return id;
  }

  /// Salva os itens de uma comunicação
  Future<void> salvarItens(
    int comunicacaoId,
    List<ItemComunicacao> itens,
  ) async {
    final db = await _databaseHelper.database;

    // Remove itens antigos
    await db.delete(
      'comunicacao_itens',
      where: 'comunicacaoId = ?',
      whereArgs: [comunicacaoId],
    );

    // Insere novos itens
    for (final item in itens) {
      await db.insert('comunicacao_itens', {
        'comunicacaoId': comunicacaoId,
        'tipo': item.tipo,
        'nome': item.nome,
        'detalhe': item.detalhe,
      });
    }
    DatabaseHelper.instance.notifyChange();
  }

  /// Busca todas as comunicações (histórico)
  Future<List<ComunicacaoModel>> listar() async {
    final db = await _databaseHelper.database;

    final maps = await db.query('comunicacoes', orderBy: 'data DESC');

    final comunicacoes = <ComunicacaoModel>[];

    for (final map in maps) {
      final itens = await _buscarItens(db, map['id'] as int);
      comunicacoes.add(
        ComunicacaoModel(
          id: map['id'] as int,
          data: DateTime.parse(map['data'] as String),
          itens: itens,
          visualizada: (map['visualizada'] as int) == 1,
          confirmada: (map['confirmada'] as int) == 1,
          lembrarDepois: map['lembrarDepois'] != null
              ? DateTime.parse(map['lembrarDepois'] as String)
              : null,
        ),
      );
    }

    return comunicacoes;
  }

  /// Busca itens de uma comunicação
  Future<List<ItemComunicacao>> _buscarItens(
    Database db,
    int comunicacaoId,
  ) async {
    final maps = await db.query(
      'comunicacao_itens',
      where: 'comunicacaoId = ?',
      whereArgs: [comunicacaoId],
    );

    return maps
        .map(
          (map) => ItemComunicacao(
            tipo: map['tipo'] as String,
            nome: map['nome'] as String,
            detalhe: map['detalhe'] as String?,
          ),
        )
        .toList();
  }

  /// Limpa todo o histórico
  Future<void> limparHistorico() async {
    final db = await _databaseHelper.database;
    await db.delete('comunicacao_itens');
    await db.delete('comunicacoes');
    DatabaseHelper.instance.notifyChange();
  }

  /// Remove uma comunicação específica
  Future<void> excluir(int id) async {
    final db = await _databaseHelper.database;
    await db.delete(
      'comunicacao_itens',
      where: 'comunicacaoId = ?',
      whereArgs: [id],
    );
    await db.delete('comunicacoes', where: 'id = ?', whereArgs: [id]);
    DatabaseHelper.instance.notifyChange();
  }
}
