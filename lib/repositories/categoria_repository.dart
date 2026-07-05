import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/categoria_model.dart';

class CategoriaRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  /// Inserir categoria
  Future<int> inserir(CategoriaModel categoria) async {
    final Database db = await _databaseHelper.database;

    return await db.insert(
      'categorias',
      categoria.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Listar todas as categorias
  Future<List<CategoriaModel>> listar() async {
    final Database db = await _databaseHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'categorias',
      orderBy: 'nome ASC',
    );

    return maps.map((map) => CategoriaModel.fromMap(map)).toList();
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

    return await db.update(
      'categorias',
      categoria.toMap(),
      where: 'id = ?',
      whereArgs: [categoria.id],
    );
  }

  /// Excluir categoria
  Future<int> excluir(int id) async {
    final Database db = await _databaseHelper.database;

    return await db.delete('categorias', where: 'id = ?', whereArgs: [id]);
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
    ];

    for (var categoria in categoriasPadrao) {
      await db.insert(
        'categorias',
        categoria.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }
}
