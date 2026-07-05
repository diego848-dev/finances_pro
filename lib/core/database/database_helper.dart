import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../../repositories/categoria_repository.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();

    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();

    final path = join(databasePath, 'controle_financeiro.db');

    return await openDatabase(
      path,
      version: 5,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute(_createCategorias);

    await db.execute(_createTransacoes);

    await db.execute(_createRecorrencias);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE categorias ADD COLUMN isPadrao INTEGER NOT NULL DEFAULT 0',
      );
    } else if (oldVersion == 2) {
      final columns = await db.rawQuery('PRAGMA table_info(categorias)');
      final hasIsPadrao = columns.any((column) => column['name'] == 'isPadrao');

      if (!hasIsPadrao) {
        await db.execute(
          'ALTER TABLE categorias ADD COLUMN isPadrao INTEGER NOT NULL DEFAULT 0',
        );
        await db.execute('UPDATE categorias SET isPadrao = padrao');
      }
    }

    if (oldVersion < 4) {
      final columns = await db.rawQuery('PRAGMA table_info(transacoes)');
      final hasTransacoes = columns.any((column) => column['name'] == 'id');

      if (!hasTransacoes) {
        await db.execute(_createTransacoes);
      }
    }
  }

  Future<void> inicializarDadosPadrao() async {
    final categoriaRepository = CategoriaRepository();

    final isEmpty = await categoriaRepository.isEmpty();

    if (isEmpty) {
      await categoriaRepository.inserirCategoriasPadrao();
    }

    // Sempre verifica e insere categorias de receita se faltarem
    await categoriaRepository.verificarEInserirCategoriasReceita();
  }

  static const String _createCategorias = '''
    CREATE TABLE categorias (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nome TEXT NOT NULL,
      icone INTEGER NOT NULL,
      cor INTEGER NOT NULL,
      tipo TEXT NOT NULL,
      isPadrao INTEGER NOT NULL DEFAULT 0
    );
  ''';

  static const String _createTransacoes = '''
    CREATE TABLE transacoes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      descricao TEXT NOT NULL,
      valor REAL NOT NULL,
      data TEXT NOT NULL,
      categoriaId INTEGER NOT NULL,
      tipo TEXT NOT NULL,
      pago INTEGER NOT NULL DEFAULT 0,
      recorrente INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY (categoriaId) REFERENCES categorias(id)
    );
  ''';

  static const String _createRecorrencias = '''
    CREATE TABLE recorrencias (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      descricao TEXT NOT NULL,
      valor REAL NOT NULL,
      categoriaId INTEGER NOT NULL,
      tipo TEXT NOT NULL,
      dia INTEGER NOT NULL,
      ativo INTEGER NOT NULL DEFAULT 1,
      FOREIGN KEY (categoriaId) REFERENCES categorias(id)
    );
  ''';
}
