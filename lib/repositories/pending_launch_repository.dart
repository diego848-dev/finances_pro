import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/pending_launch_model.dart';

class PendingLaunchRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  static const String _createPendingLaunchesTable = '''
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
    )
  ''';

  Future<void> _ensureTable(DatabaseExecutor executor) async {
    await executor.execute(_createPendingLaunchesTable);
    await _ensureColumns(executor);
  }

  Future<void> _ensureColumns(DatabaseExecutor executor) async {
    final columns = await executor.rawQuery(
      'PRAGMA table_info(pending_launches)',
    );
    final columnNames = columns.map((c) => c['name'] as String).toSet();

    if (!columnNames.contains('deferredAt')) {
      await executor.execute(
        'ALTER TABLE pending_launches ADD COLUMN deferredAt TEXT',
      );
    }

    if (!columnNames.contains('remindAt')) {
      await executor.execute(
        'ALTER TABLE pending_launches ADD COLUMN remindAt TEXT',
      );
    }
  }

  Future<List<PendingLaunchModel>> listarPendentes() async {
    final db = await _databaseHelper.database;
    await _ensureTable(db);

    final maps = await db.query(
      'pending_launches',
      orderBy:
          'CASE WHEN status = \'queued\' THEN 0 ELSE 1 END, createdAt ASC, id ASC',
    );

    return maps.map(PendingLaunchModel.fromMap).toList();
  }

  Future<int> inserir(PendingLaunchModel launch) async {
    final db = await _databaseHelper.database;
    final id = await inserirComExecutor(db, launch);
    DatabaseHelper.instance.notifyChange();
    return id;
  }

  Future<int> inserirComExecutor(
    DatabaseExecutor executor,
    PendingLaunchModel launch,
  ) async {
    await _ensureTable(executor);
    return executor.insert(
      'pending_launches',
      launch.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<bool> existePendenteComExecutor(
    DatabaseExecutor executor, {
    required PendingLaunchSourceType sourceType,
    required int sourceId,
    required String transactionDate,
    int? installmentNumber,
  }) async {
    await _ensureTable(executor);

    final whereClauses = <String>[
      'sourceType = ?',
      'sourceId = ?',
      'transactionDate = ?',
    ];
    final whereArgs = <Object?>[sourceType.name, sourceId, transactionDate];

    if (installmentNumber == null) {
      whereClauses.add('installmentNumber IS NULL');
    } else {
      whereClauses.add('installmentNumber = ?');
      whereArgs.add(installmentNumber);
    }

    final result = await executor.query(
      'pending_launches',
      columns: const ['id'],
      where: whereClauses.join(' AND '),
      whereArgs: whereArgs,
      limit: 1,
    );

    return result.isNotEmpty;
  }

  Future<void> atualizarStatus(int id, PendingLaunchStatus status) async {
    final db = await _databaseHelper.database;
    await _ensureTable(db);
    await db.update(
      'pending_launches',
      {'status': status.name},
      where: 'id = ?',
      whereArgs: [id],
    );
    DatabaseHelper.instance.notifyChange();
  }

  Future<void> atualizarAdiamento({
    required int id,
    required DateTime deferredAt,
    required DateTime remindAt,
  }) async {
    final db = await _databaseHelper.database;
    await _ensureTable(db);
    await db.update(
      'pending_launches',
      {
        'status': PendingLaunchStatus.deferred.name,
        'deferredAt': deferredAt.toIso8601String(),
        'remindAt': remindAt.toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    DatabaseHelper.instance.notifyChange();
  }

  Future<int> reativarPendenciasComLembreteVencido({DateTime? now}) async {
    final db = await _databaseHelper.database;
    await _ensureTable(db);

    final referencia = (now ?? DateTime.now()).toIso8601String();
    return db.update(
      'pending_launches',
      {'status': PendingLaunchStatus.queued.name, 'remindAt': null},
      where: 'status = ? AND remindAt IS NOT NULL AND remindAt <= ?',
      whereArgs: [PendingLaunchStatus.deferred.name, referencia],
    );
  }

  Future<void> excluir(int id) async {
    final db = await _databaseHelper.database;
    await _ensureTable(db);
    await db.delete('pending_launches', where: 'id = ?', whereArgs: [id]);
    DatabaseHelper.instance.notifyChange();
  }
}
