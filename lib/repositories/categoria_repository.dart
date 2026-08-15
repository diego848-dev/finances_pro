import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/categoria_model.dart';

class CategoriaRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  /// Inserir categoria
  Future<int> inserir(CategoriaModel categoria) async {
    final Database db = await _databaseHelper.database;
    final id = await db.insert(
      'categorias',
      categoria.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    DatabaseHelper.instance.notifyChange();
    return id;
  }

  /// Listar todas as categorias
  Future<List<CategoriaModel>> listar() async {
    final Database db = await _databaseHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'categorias',
      orderBy: 'nome ASC',
    );

    final result = maps.map((map) => CategoriaModel.fromMap(map)).toList();

    debugPrint(
      '[DEBUG Repository] Categorias listadas do banco: ${result.length}',
    );
    for (var cat in result) {
      debugPrint('  [DB] ${cat.nome} - tipo: ${cat.tipo}');
    }

    return result;
  }

  /// Buscar categoria pelo ID
  Future<CategoriaModel?> buscarPorId(int id) async {
    final Database db = await _databaseHelper.database;

    final result = await db.query(
      'categorias',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (result.isEmpty) return null;

    return CategoriaModel.fromMap(result.first);
  }

  /// Atualizar categoria
  Future<int> atualizar(CategoriaModel categoria) async {
    final Database db = await _databaseHelper.database;
    final updated = await db.update(
      'categorias',
      categoria.toMap(),
      where: 'id = ?',
      whereArgs: [categoria.id],
    );
    DatabaseHelper.instance.notifyChange();
    return updated;
  }

  /// Excluir categoria
  Future<int> excluir(int id) async {
    final Database db = await _databaseHelper.database;
    final removed = await db.delete(
      'categorias',
      where: 'id = ?',
      whereArgs: [id],
    );
    DatabaseHelper.instance.notifyChange();
    return removed;
  }

  /// Verifica se existe alguma categoria cadastrada
  Future<bool> isEmpty() async {
    final db = await _databaseHelper.database;

    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM categorias',
    );

    final count = Sqflite.firstIntValue(result) ?? 0;

    return count == 0;
  }

  /// Inserir categorias padrão
  Future<void> inserirCategoriasPadrao() async {
    final db = await _databaseHelper.database;

    final categoriasPadrao = [
      CategoriaModel(
        nome: "Alimentação",
        icone: 0xe57a,
        cor: 0xFFE53935,
        tipo: "Despesa",
        isPadrao: true,
      ),
      CategoriaModel(
        nome: "Transporte",
        icone: 0xe531,
        cor: 0xFF1E88E5,
        tipo: "Despesa",
        isPadrao: true,
      ),
      CategoriaModel(
        nome: "Casa",
        icone: 0xe88a,
        cor: 0xFF43A047,
        tipo: "Despesa",
        isPadrao: true,
      ),
      CategoriaModel(
        nome: "Contas",
        icone: 0xe3af,
        cor: 0xFFFFA000,
        tipo: "Despesa",
        isPadrao: true,
      ),
      CategoriaModel(
        nome: "Saúde",
        icone: 0xe87d,
        cor: 0xFFEC407A,
        tipo: "Despesa",
        isPadrao: true,
      ),
      CategoriaModel(
        nome: "Lazer",
        icone: 0xe338,
        cor: 0xFF8E24AA,
        tipo: "Despesa",
        isPadrao: true,
      ),
      CategoriaModel(
        nome: "Educação",
        icone: 0xe80c,
        cor: 0xFF3949AB,
        tipo: "Despesa",
        isPadrao: true,
      ),
      CategoriaModel(
        nome: "Pets",
        icone: 0xe91d,
        cor: 0xFF6D4C41,
        tipo: "Despesa",
        isPadrao: true,
      ),
      CategoriaModel(
        nome: "Assinaturas",
        icone: 0xe8d1,
        cor: 0xFF00ACC1,
        tipo: "Despesa",
        isPadrao: true,
      ),
      CategoriaModel(
        nome: "Outros",
        icone: 0xe3b7,
        cor: 0xFF757575,
        tipo: "Despesa",
        isPadrao: true,
      ),
      CategoriaModel(
        nome: "Salário",
        icone: 0xe3d5,
        cor: 0xFF66BB6A,
        tipo: "Receita",
        isPadrao: true,
      ),
      CategoriaModel(
        nome: "Freelance",
        icone: 0xe334,
        cor: 0xFF29B6F6,
        tipo: "Receita",
        isPadrao: true,
      ),
      CategoriaModel(
        nome: "Investimentos",
        icone: 0xe54e,
        cor: 0xFFFFA726,
        tipo: "Receita",
        isPadrao: true,
      ),
      CategoriaModel(
        nome: "Outros ganhos",
        icone: 0xe3b7,
        cor: 0xFF9CCC65,
        tipo: "Receita",
        isPadrao: true,
      ),
    ];

    debugPrint(
      '[DEBUG Repository] Iniciando inserção de ${categoriasPadrao.length} categorias padrão',
    );
    for (var categoria in categoriasPadrao) {
      debugPrint('  [INSERT] ${categoria.nome} (tipo: ${categoria.tipo})');
      await db.insert(
        'categorias',
        categoria.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    DatabaseHelper.instance.notifyChange();
  }

  /// Verifica se existem categorias de RECEITA. Se não, insere as 4 padrão
  Future<void> verificarEInserirCategoriasReceita() async {
    final db = await _databaseHelper.database;

    // Contar categorias de RECEITA
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM categorias WHERE tipo = ?',
      ['Receita'],
    );

    final count = Sqflite.firstIntValue(result) ?? 0;

    // Se não há categorias de Receita, inserir as 4 padrão
    if (count == 0) {
      debugPrint(
        '[DEBUG Repository] Nenhuma categoria de RECEITA encontrada. Inserindo 4 padrão...',
      );

      final categoriasReceita = [
        CategoriaModel(
          nome: "Salário",
          icone: 0xe59f,
          cor: 0xFF4CAF50,
          tipo: "Receita",
          isPadrao: true,
        ),
        CategoriaModel(
          nome: "Freelance",
          icone: 0xe919,
          cor: 0xFF2196F3,
          tipo: "Receita",
          isPadrao: true,
        ),
        CategoriaModel(
          nome: "Investimentos",
          icone: 0xe3ce,
          cor: 0xFFFF9800,
          tipo: "Receita",
          isPadrao: true,
        ),
        CategoriaModel(
          nome: "Outros ganhos",
          icone: 0xe3b7,
          cor: 0xFF9CCC65,
          tipo: "Receita",
          isPadrao: true,
        ),
      ];

      for (var categoria in categoriasReceita) {
        debugPrint('  [INSERT RECEITA] ${categoria.nome}');
        await db.insert(
          'categorias',
          categoria.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }

      debugPrint(
        '[DEBUG Repository] ✓ 4 categorias de RECEITA inseridas com sucesso!',
      );
      DatabaseHelper.instance.notifyChange();
    } else {
      debugPrint(
        '[DEBUG Repository] Categorias de RECEITA já existem ($count). Pulando inserção.',
      );
    }
  }
}
