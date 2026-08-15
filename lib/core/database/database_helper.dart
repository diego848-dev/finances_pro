import 'dart:async';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../../repositories/categoria_repository.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _database;
  // Stream controller to notify listeners when database changes occur.
  // Call `DatabaseHelper.instance.notifyChange()` after performing writes
  // (in repositories) to trigger reanalysis in AI.
  final StreamController<void> _changeController =
      StreamController<void>.broadcast();

  Stream<void> get onChange => _changeController.stream;

  void notifyChange() {
    if (!_changeController.isClosed) {
      _changeController.add(null);
    }
  }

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
      version: 15,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute(_createCategorias);
    await db.execute(_createTransacoes);
    await db.execute(_createRecorrencias);
    await db.execute(_createParcelamentos);
    await db.execute(_createCreditCards);
    await db.execute(_createCreditCardInvoices);
    await db.execute(_createCreditCardInstallments);
    await db.execute(_createFoodCards);
    await db.execute(_createComunicacoes);
    await db.execute(_createComunicacaoItens);
    await db.execute(_createPendingLaunches);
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

    if (oldVersion < 8) {
      final columns = await db.rawQuery('PRAGMA table_info(transacoes)');
      final columnNames = columns.map((c) => c['name'] as String).toSet();

      if (!columnNames.contains('origem')) {
        await db.execute(
          "ALTER TABLE transacoes ADD COLUMN origem TEXT NOT NULL DEFAULT 'manual'",
        );
      }
    }

    if (oldVersion < 6) {
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='recorrencias'",
      );

      if (tables.isEmpty) {
        await db.execute(_createRecorrencias);
      } else {
        final columns = await db.rawQuery('PRAGMA table_info(recorrencias)');
        final columnNames = columns.map((c) => c['name'] as String).toSet();

        if (!columnNames.contains('ultimaGeracao')) {
          await db.execute(
            'ALTER TABLE recorrencias ADD COLUMN ultimaGeracao TEXT',
          );
        }
        if (!columnNames.contains('criadoEm')) {
          await db.execute(
            "ALTER TABLE recorrencias ADD COLUMN criadoEm TEXT NOT NULL DEFAULT ''",
          );
        }
      }
    }

    if (oldVersion < 7) {
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='parcelamentos'",
      );

      if (tables.isEmpty) {
        await db.execute(_createParcelamentos);
      } else {
        final columns = await db.rawQuery('PRAGMA table_info(parcelamentos)');
        final columnNames = columns.map((c) => c['name'] as String).toSet();

        if (!columnNames.contains('ultimaGeracao')) {
          await db.execute(
            'ALTER TABLE parcelamentos ADD COLUMN ultimaGeracao TEXT',
          );
        }
        if (!columnNames.contains('criadoEm')) {
          await db.execute(
            "ALTER TABLE parcelamentos ADD COLUMN criadoEm TEXT NOT NULL DEFAULT ''",
          );
        }
        if (!columnNames.contains('parcelaAtual')) {
          await db.execute(
            'ALTER TABLE parcelamentos ADD COLUMN parcelaAtual INTEGER NOT NULL DEFAULT 1',
          );
        }
      }
    }

    if (oldVersion < 9) {
      await _migrarRecorrenciasParaProximaExecucao(db);
      await _migrarParcelamentosParaProximaParcela(db);
    }

    if (oldVersion < 10) {
      await _migrarFormaPagamento(db);
    }

    if (oldVersion < 11) {
      await _migrarCartaoCreditoEValeAlimentacao(db);
    }

    if (oldVersion < 12) {
      await _migrarFaturasPagamentoParcial(db);
    }

    if (oldVersion < 13) {
      await _criarTabelasComunicacao(db);
    }

    if (oldVersion < 14) {
      await _criarTabelaLancamentosPendentes(db);
    }

    if (oldVersion < 15) {
      await _migrarPendenciasComAdiamento(db);
    }
  }

  Future<void> _migrarPendenciasComAdiamento(Database db) async {
    final tabelas = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='pending_launches'",
    );

    if (tabelas.isEmpty) {
      await db.execute(_createPendingLaunches);
      return;
    }

    final columns = await db.rawQuery('PRAGMA table_info(pending_launches)');
    final columnNames = columns.map((c) => c['name'] as String).toSet();

    if (!columnNames.contains('deferredAt')) {
      await db.execute(
        'ALTER TABLE pending_launches ADD COLUMN deferredAt TEXT',
      );
    }

    if (!columnNames.contains('remindAt')) {
      await db.execute('ALTER TABLE pending_launches ADD COLUMN remindAt TEXT');
    }
  }

  Future<void> _criarTabelasComunicacao(Database db) async {
    final tabelas = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='comunicacoes'",
    );

    if (tabelas.isEmpty) {
      await db.execute(_createComunicacoes);
      await db.execute(_createComunicacaoItens);
    }
  }

  Future<void> _criarTabelaLancamentosPendentes(Database db) async {
    final tabelas = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='pending_launches'",
    );

    if (tabelas.isEmpty) {
      await db.execute(_createPendingLaunches);
    }
  }

  Future<void> _migrarFaturasPagamentoParcial(Database db) async {
    final columns = await db.rawQuery(
      'PRAGMA table_info(credit_card_invoices)',
    );
    final columnNames = columns.map((c) => c['name'] as String).toSet();

    if (!columnNames.contains('valorPago')) {
      await db.execute(
        'ALTER TABLE credit_card_invoices ADD COLUMN valorPago REAL NOT NULL DEFAULT 0',
      );
    }
    if (!columnNames.contains('valorRolado')) {
      await db.execute(
        'ALTER TABLE credit_card_invoices ADD COLUMN valorRolado REAL NOT NULL DEFAULT 0',
      );
    }

    await db.execute('''
      UPDATE credit_card_invoices
      SET valorPago = valorTotal
      WHERE status = 'paga' AND valorPago = 0
    ''');
  }

  Future<void> _migrarCartaoCreditoEValeAlimentacao(Database db) async {
    final transacoesColumns = await db.rawQuery(
      'PRAGMA table_info(transacoes)',
    );
    final transacoesColumnNames = transacoesColumns
        .map((c) => c['name'] as String)
        .toSet();

    if (!transacoesColumnNames.contains('cartaoCreditoId')) {
      await db.execute(
        'ALTER TABLE transacoes ADD COLUMN cartaoCreditoId INTEGER',
      );
    }
    if (!transacoesColumnNames.contains('foodCardId')) {
      await db.execute('ALTER TABLE transacoes ADD COLUMN foodCardId INTEGER');
    }
    if (!transacoesColumnNames.contains('quantidadeParcelas')) {
      await db.execute(
        'ALTER TABLE transacoes ADD COLUMN quantidadeParcelas INTEGER NOT NULL DEFAULT 1',
      );
    }

    final recorrenciasColumns = await db.rawQuery(
      'PRAGMA table_info(recorrencias)',
    );
    final recorrenciasColumnNames = recorrenciasColumns
        .map((c) => c['name'] as String)
        .toSet();

    if (!recorrenciasColumnNames.contains('cartaoCreditoId')) {
      await db.execute(
        'ALTER TABLE recorrencias ADD COLUMN cartaoCreditoId INTEGER',
      );
    }
    if (!recorrenciasColumnNames.contains('foodCardId')) {
      await db.execute(
        'ALTER TABLE recorrencias ADD COLUMN foodCardId INTEGER',
      );
    }

    final parcelamentosColumns = await db.rawQuery(
      'PRAGMA table_info(parcelamentos)',
    );
    final parcelamentosColumnNames = parcelamentosColumns
        .map((c) => c['name'] as String)
        .toSet();

    if (!parcelamentosColumnNames.contains('cartaoCreditoId')) {
      await db.execute(
        'ALTER TABLE parcelamentos ADD COLUMN cartaoCreditoId INTEGER',
      );
    }

    final creditCardTables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='credit_cards'",
    );
    if (creditCardTables.isEmpty) {
      await db.execute(_createCreditCards);
    }

    final invoicesTables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='credit_card_invoices'",
    );
    if (invoicesTables.isEmpty) {
      await db.execute(_createCreditCardInvoices);
    }

    final installmentsTables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='credit_card_installments'",
    );
    if (installmentsTables.isEmpty) {
      await db.execute(_createCreditCardInstallments);
    }

    final foodCardsTables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='food_cards'",
    );
    if (foodCardsTables.isEmpty) {
      await db.execute(_createFoodCards);
    }
  }

  Future<void> _migrarFormaPagamento(Database db) async {
    final transacoesColumns = await db.rawQuery(
      'PRAGMA table_info(transacoes)',
    );
    final transacoesColumnNames = transacoesColumns
        .map((c) => c['name'] as String)
        .toSet();

    if (!transacoesColumnNames.contains('formaPagamento')) {
      await db.execute(
        "ALTER TABLE transacoes ADD COLUMN formaPagamento TEXT NOT NULL DEFAULT 'pix'",
      );
    }

    final recorrenciasTables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='recorrencias'",
    );
    if (recorrenciasTables.isNotEmpty) {
      final recorrenciasColumns = await db.rawQuery(
        'PRAGMA table_info(recorrencias)',
      );
      final recorrenciasColumnNames = recorrenciasColumns
          .map((c) => c['name'] as String)
          .toSet();

      if (!recorrenciasColumnNames.contains('formaPagamento')) {
        await db.execute(
          "ALTER TABLE recorrencias ADD COLUMN formaPagamento TEXT NOT NULL DEFAULT 'pix'",
        );
      }
    }
  }

  Future<void> _migrarRecorrenciasParaProximaExecucao(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(recorrencias)');
    final columnNames = columns.map((c) => c['name'] as String).toSet();

    if (!columnNames.contains('ativa')) {
      await db.execute(
        'ALTER TABLE recorrencias ADD COLUMN ativa INTEGER NOT NULL DEFAULT 1',
      );
    }
    if (!columnNames.contains('dataPrimeiraExecucao')) {
      await db.execute(
        "ALTER TABLE recorrencias ADD COLUMN dataPrimeiraExecucao TEXT NOT NULL DEFAULT ''",
      );
    }
    if (!columnNames.contains('proximaExecucao')) {
      await db.execute(
        "ALTER TABLE recorrencias ADD COLUMN proximaExecucao TEXT NOT NULL DEFAULT ''",
      );
    }

    await db.execute('UPDATE recorrencias SET ativa = COALESCE(ativo, 1)');

    final rows = await db.query(
      'recorrencias',
      columns: [
        'id',
        'dia',
        'criadoEm',
        'dataPrimeiraExecucao',
        'proximaExecucao',
      ],
    );

    for (final row in rows) {
      final id = row['id'] as int?;
      if (id == null) continue;

      final dia = (row['dia'] as int?) ?? 1;
      final criadoEm = row['criadoEm'] as String?;
      final referencia = _parseDateOrNull(criadoEm) ?? DateTime.now();
      final primeiraExecucao = _calcularPrimeiraExecucaoPorDia(
        dia: dia,
        referencia: referencia,
      );

      final dataPrimeiraExecucaoAtual =
          (row['dataPrimeiraExecucao'] as String?) ?? '';
      final proximaExecucaoAtual = (row['proximaExecucao'] as String?) ?? '';

      await db.update(
        'recorrencias',
        {
          if (dataPrimeiraExecucaoAtual.isEmpty)
            'dataPrimeiraExecucao': _toDateOnly(primeiraExecucao),
          if (proximaExecucaoAtual.isEmpty)
            'proximaExecucao': _toDateOnly(primeiraExecucao),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    }
  }

  Future<void> _migrarParcelamentosParaProximaParcela(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(parcelamentos)');
    final columnNames = columns.map((c) => c['name'] as String).toSet();

    if (!columnNames.contains('ativa')) {
      await db.execute(
        'ALTER TABLE parcelamentos ADD COLUMN ativa INTEGER NOT NULL DEFAULT 1',
      );
    }
    if (!columnNames.contains('dataPrimeiraParcela')) {
      await db.execute(
        "ALTER TABLE parcelamentos ADD COLUMN dataPrimeiraParcela TEXT NOT NULL DEFAULT ''",
      );
    }
    if (!columnNames.contains('proximaParcela')) {
      await db.execute(
        "ALTER TABLE parcelamentos ADD COLUMN proximaParcela TEXT NOT NULL DEFAULT ''",
      );
    }
    if (!columnNames.contains('totalParcelas')) {
      await db.execute(
        'ALTER TABLE parcelamentos ADD COLUMN totalParcelas INTEGER NOT NULL DEFAULT 1',
      );
    }
    if (!columnNames.contains('encerrado')) {
      await db.execute(
        'ALTER TABLE parcelamentos ADD COLUMN encerrado INTEGER NOT NULL DEFAULT 0',
      );
    }

    await db.execute('UPDATE parcelamentos SET ativa = COALESCE(ativo, 1)');
    await db.execute(
      'UPDATE parcelamentos SET totalParcelas = COALESCE(quantidadeParcelas, totalParcelas, 1)',
    );

    final rows = await db.query(
      'parcelamentos',
      columns: [
        'id',
        'dia',
        'criadoEm',
        'parcelaAtual',
        'totalParcelas',
        'dataPrimeiraParcela',
        'proximaParcela',
      ],
    );

    for (final row in rows) {
      final id = row['id'] as int?;
      if (id == null) continue;

      final dia = (row['dia'] as int?) ?? 1;
      final criadoEm = row['criadoEm'] as String?;
      final referencia = _parseDateOrNull(criadoEm) ?? DateTime.now();
      final primeiraParcela = _calcularPrimeiraExecucaoPorDia(
        dia: dia,
        referencia: referencia,
      );

      final totalParcelas = (row['totalParcelas'] as int?) ?? 1;
      final parcelaAtualLegada = (row['parcelaAtual'] as int?) ?? 1;
      final parcelaAtual = parcelaAtualLegada > 0 ? parcelaAtualLegada - 1 : 0;
      final proximaParcela = _adicionarMeses(primeiraParcela, parcelaAtual);
      final dataPrimeiraParcelaAtual =
          (row['dataPrimeiraParcela'] as String?) ?? '';
      final proximaParcelaAtual = (row['proximaParcela'] as String?) ?? '';

      await db.update(
        'parcelamentos',
        {
          'parcelaAtual': parcelaAtual,
          'encerrado': parcelaAtual >= totalParcelas ? 1 : 0,
          if (dataPrimeiraParcelaAtual.isEmpty)
            'dataPrimeiraParcela': _toDateOnly(primeiraParcela),
          if (proximaParcelaAtual.isEmpty)
            'proximaParcela': _toDateOnly(proximaParcela),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    }
  }

  DateTime _calcularPrimeiraExecucaoPorDia({
    required int dia,
    required DateTime referencia,
  }) {
    final base = DateTime(referencia.year, referencia.month, referencia.day);
    final diaNormalizado = dia < 1 ? 1 : (dia > 31 ? 31 : dia);
    final ultimoDiaMes = DateTime(base.year, base.month + 1, 0).day;
    final diaEfetivo = diaNormalizado > ultimoDiaMes
        ? ultimoDiaMes
        : diaNormalizado;
    final candidato = DateTime(base.year, base.month, diaEfetivo);

    if (!candidato.isBefore(base)) {
      return candidato;
    }

    final proximoMes = DateTime(base.year, base.month + 1, 1);
    final ultimoDiaProximoMes = DateTime(
      proximoMes.year,
      proximoMes.month + 1,
      0,
    ).day;
    final proximoDia = diaNormalizado > ultimoDiaProximoMes
        ? ultimoDiaProximoMes
        : diaNormalizado;

    return DateTime(proximoMes.year, proximoMes.month, proximoDia);
  }

  DateTime _adicionarMeses(DateTime data, int meses) {
    final totalMeses = (data.month - 1) + meses;
    final ano = data.year + (totalMeses ~/ 12);
    final mes = (totalMeses % 12) + 1;
    final ultimoDiaMes = DateTime(ano, mes + 1, 0).day;
    final dia = data.day > ultimoDiaMes ? ultimoDiaMes : data.day;

    return DateTime(ano, mes, dia);
  }

  DateTime? _parseDateOrNull(String? value) {
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  String _toDateOnly(DateTime data) {
    final ano = data.year.toString().padLeft(4, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final dia = data.day.toString().padLeft(2, '0');
    return '$ano-$mes-$dia';
  }

  Future<void> inicializarDadosPadrao() async {
    final categoriaRepository = CategoriaRepository();

    final isEmpty = await categoriaRepository.isEmpty();

    if (isEmpty) {
      await categoriaRepository.inserirCategoriasPadrao();
    }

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
      formaPagamento TEXT NOT NULL DEFAULT 'pix',
      cartaoCreditoId INTEGER,
      foodCardId INTEGER,
      quantidadeParcelas INTEGER NOT NULL DEFAULT 1,
      origem TEXT NOT NULL DEFAULT 'manual',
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
      formaPagamento TEXT NOT NULL DEFAULT 'pix',
      cartaoCreditoId INTEGER,
      foodCardId INTEGER,
      dia INTEGER NOT NULL,
      ativo INTEGER NOT NULL DEFAULT 1,
      ativa INTEGER NOT NULL DEFAULT 1,
      dataPrimeiraExecucao TEXT NOT NULL,
      proximaExecucao TEXT NOT NULL,
      ultimaGeracao TEXT,
      criadoEm TEXT NOT NULL DEFAULT '',
      FOREIGN KEY (categoriaId) REFERENCES categorias(id)
    );
  ''';

  static const String _createParcelamentos = '''
    CREATE TABLE parcelamentos (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      descricao TEXT NOT NULL,
      valorParcela REAL NOT NULL,
      quantidadeParcelas INTEGER NOT NULL,
      totalParcelas INTEGER NOT NULL,
      parcelaAtual INTEGER NOT NULL DEFAULT 0,
      categoriaId INTEGER NOT NULL,
      formaPagamento TEXT NOT NULL,
      cartaoCreditoId INTEGER,
      tipo TEXT NOT NULL,
      dia INTEGER NOT NULL,
      ativo INTEGER NOT NULL DEFAULT 1,
      ativa INTEGER NOT NULL DEFAULT 1,
      encerrado INTEGER NOT NULL DEFAULT 0,
      dataPrimeiraParcela TEXT NOT NULL,
      proximaParcela TEXT NOT NULL,
      ultimaGeracao TEXT,
      criadoEm TEXT NOT NULL,
      FOREIGN KEY (categoriaId) REFERENCES categorias(id)
    );
  ''';

  static const String _createCreditCards = '''
    CREATE TABLE credit_cards (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nome TEXT NOT NULL,
      banco TEXT NOT NULL,
      bandeira TEXT NOT NULL,
      cor TEXT NOT NULL,
      limiteTotal REAL NOT NULL,
      limiteUtilizado REAL NOT NULL DEFAULT 0,
      diaFechamento INTEGER NOT NULL,
      diaVencimento INTEGER NOT NULL,
      ativo INTEGER NOT NULL DEFAULT 1,
      dataCriacao TEXT NOT NULL
    );
  ''';

  static const String _createCreditCardInvoices = '''
    CREATE TABLE credit_card_invoices (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      cartaoId INTEGER NOT NULL,
      competencia TEXT NOT NULL,
      fechamento TEXT NOT NULL,
      vencimento TEXT NOT NULL,
      valorTotal REAL NOT NULL DEFAULT 0,
      valorPago REAL NOT NULL DEFAULT 0,
      valorRolado REAL NOT NULL DEFAULT 0,
      status TEXT NOT NULL DEFAULT 'aberta',
      dataPagamento TEXT,
      contaOrigemPagamento TEXT,
      UNIQUE(cartaoId, competencia),
      FOREIGN KEY (cartaoId) REFERENCES credit_cards(id)
    );
  ''';

  static const String _createCreditCardInstallments = '''
    CREATE TABLE credit_card_installments (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      cartaoId INTEGER NOT NULL,
      invoiceId INTEGER NOT NULL,
      descricaoCompra TEXT NOT NULL,
      numero INTEGER NOT NULL,
      quantidade INTEGER NOT NULL,
      valor REAL NOT NULL,
      competencia TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'aberta',
      FOREIGN KEY (cartaoId) REFERENCES credit_cards(id),
      FOREIGN KEY (invoiceId) REFERENCES credit_card_invoices(id)
    );
  ''';

  static const String _createFoodCards = '''
    CREATE TABLE food_cards (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nome TEXT NOT NULL,
      operadora TEXT NOT NULL,
      saldoAtual REAL NOT NULL,
      saldoInicial REAL NOT NULL,
      valorRecarga REAL NOT NULL DEFAULT 0,
      diaRecarga INTEGER NOT NULL DEFAULT 1,
      recorrente INTEGER NOT NULL DEFAULT 0,
      ativo INTEGER NOT NULL DEFAULT 1,
      dataCriacao TEXT NOT NULL,
      ultimaRecargaCompetencia TEXT
    );
  ''';

  static const String _createComunicacoes = '''
    CREATE TABLE IF NOT EXISTS comunicacoes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      data TEXT NOT NULL,
      visualizada INTEGER DEFAULT 0,
      confirmada INTEGER DEFAULT 0,
      lembrarDepois TEXT
    );
  ''';

  static const String _createComunicacaoItens = '''
    CREATE TABLE IF NOT EXISTS comunicacao_itens (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      comunicacaoId INTEGER NOT NULL,
      tipo TEXT NOT NULL,
      nome TEXT NOT NULL,
      detalhe TEXT,
      FOREIGN KEY (comunicacaoId) REFERENCES comunicacoes(id) ON DELETE CASCADE
    );
  ''';

  static const String _createPendingLaunches = '''
    CREATE TABLE IF NOT EXISTS pending_launches (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      sourceType TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'queued',
      sourceId INTEGER NOT NULL,
      description TEXT NOT NULL,
      amount REAL NOT NULL,
      transactionDate TEXT NOT NULL,
      categoryId INTEGER NOT NULL,
      transactionType TEXT NOT NULL,
      paymentMethod TEXT NOT NULL DEFAULT 'pix',
      creditCardId INTEGER,
      foodCardId INTEGER,
      installmentNumber INTEGER,
      installmentTotal INTEGER,
      createdAt TEXT NOT NULL,
      deferredAt TEXT,
      remindAt TEXT,
      UNIQUE(sourceType, sourceId, transactionDate, installmentNumber)
    );
  ''';
}
