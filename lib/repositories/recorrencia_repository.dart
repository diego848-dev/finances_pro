import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/pending_launch_model.dart';
import '../models/recorrencia_model.dart';
import 'pending_launch_repository.dart';
import 'transacao_repository.dart';

class RecorrenciaRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;
  final PendingLaunchRepository _pendingLaunchRepository =
      PendingLaunchRepository();

  Future<int> inserir(RecorrenciaModel recorrencia) async {
    final Database db = await _databaseHelper.database;
    final recorrenciaPronta = _prepararParaPersistencia(recorrencia);

    final id = await db.insert(
      'recorrencias',
      recorrenciaPronta.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    DatabaseHelper.instance.notifyChange();
    return id;
  }

  Future<int> atualizar(RecorrenciaModel recorrencia) async {
    final Database db = await _databaseHelper.database;
    final recorrenciaPronta = _prepararParaPersistencia(recorrencia);

    final updated = await db.update(
      'recorrencias',
      recorrenciaPronta.toMap(),
      where: 'id = ?',
      whereArgs: [recorrencia.id],
    );
    DatabaseHelper.instance.notifyChange();
    return updated;
  }

  Future<int> excluir(int id) async {
    final Database db = await _databaseHelper.database;

    final removed = await db.delete(
      'recorrencias',
      where: 'id = ?',
      whereArgs: [id],
    );
    DatabaseHelper.instance.notifyChange();
    return removed;
  }

  Future<List<RecorrenciaModel>> listar() async {
    final Database db = await _databaseHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'recorrencias',
      orderBy: 'proximaExecucao ASC, descricao ASC',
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
      {'ativa': 1, 'ativo': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> desativar(int id) async {
    final Database db = await _databaseHelper.database;

    return await db.update(
      'recorrencias',
      {'ativa': 0, 'ativo': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<RecorrenciaModel>> listarAtivas() async {
    final Database db = await _databaseHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'recorrencias',
      where: 'ativa = ?',
      whereArgs: [1],
      orderBy: 'proximaExecucao ASC, descricao ASC',
    );

    return maps.map((map) => RecorrenciaModel.fromMap(map)).toList();
  }

  /// Verifica recorrências ativas e cria avisos pendentes até hoje.
  /// Retorna o número de pendências criadas.
  Future<int> processarRecorrencias() async {
    final transacaoRepository = TransacaoRepository();
    final Database db = await _databaseHelper.database;
    final hoje = _normalizarData(DateTime.now());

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
        if (!atual.ativa) return;

        final diaBase = _normalizarDia(atual.dia);
        var proximaExecucao =
            _parseDateOnly(atual.proximaExecucao) ??
            _calcularPrimeiraExecucao(dia: diaBase, referencia: hoje);
        int protecaoLoop = 0;

        while (!proximaExecucao.isAfter(hoje)) {
          final dataReferencia = _toDateOnly(proximaExecucao);

          final existe = await transacaoRepository
              .existeTransacaoAutomaticaNaData(
                txn,
                origem: 'recorrencia',
                descricao: atual.descricao,
                categoriaId: atual.categoriaId,
                tipo: atual.tipo,
                dataReferencia: dataReferencia,
                valor: atual.valor,
              );

          final existePendente = await _pendingLaunchRepository
              .existePendenteComExecutor(
                txn,
                sourceType: PendingLaunchSourceType.recurring,
                sourceId: id,
                transactionDate: dataReferencia,
              );

          if (!existe && !existePendente) {
            await _pendingLaunchRepository.inserirComExecutor(
              txn,
              PendingLaunchModel(
                sourceType: PendingLaunchSourceType.recurring,
                status: PendingLaunchStatus.queued,
                sourceId: id,
                description: atual.descricao,
                amount: atual.valor,
                transactionDate: dataReferencia,
                categoryId: atual.categoriaId,
                transactionType: atual.tipo,
                paymentMethod: atual.formaPagamento,
                creditCardId: atual.cartaoCreditoId,
                foodCardId: atual.foodCardId,
                createdAt: DateTime.now(),
              ),
            );

            geradas++;
          }

          proximaExecucao = _avancarProximoMes(
            dataAtual: proximaExecucao,
            diaBase: diaBase,
          );

          protecaoLoop++;
          if (protecaoLoop > 240) {
            break;
          }
        }

        await txn.update(
          'recorrencias',
          {'proximaExecucao': _toDateOnly(proximaExecucao), 'dia': diaBase},
          where: 'id = ?',
          whereArgs: [id],
        );
      });
    }

    return geradas;
  }

  RecorrenciaModel _prepararParaPersistencia(RecorrenciaModel recorrencia) {
    final diaBase = _normalizarDia(recorrencia.dia);
    final referencia = _normalizarData(DateTime.now());
    final primeiraExecucao =
        _parseDateOnly(recorrencia.dataPrimeiraExecucao) ??
        _calcularPrimeiraExecucao(dia: diaBase, referencia: referencia);
    final proximaExecucao =
        _parseDateOnly(recorrencia.proximaExecucao) ?? primeiraExecucao;

    return recorrencia.copyWith(
      dia: diaBase,
      formaPagamento: _normalizarFormaPagamento(recorrencia.formaPagamento),
      ativa: recorrencia.ativa,
      dataPrimeiraExecucao: _toDateOnly(primeiraExecucao),
      proximaExecucao: _toDateOnly(proximaExecucao),
      criadoEm: recorrencia.criadoEm.isEmpty
          ? DateTime.now().toIso8601String()
          : recorrencia.criadoEm,
    );
  }

  DateTime _calcularPrimeiraExecucao({
    required int dia,
    required DateTime referencia,
  }) {
    final hoje = _normalizarData(referencia);
    final ultimoDiaMes = DateTime(hoje.year, hoje.month + 1, 0).day;
    final diaEfetivo = dia > ultimoDiaMes ? ultimoDiaMes : dia;
    final candidato = DateTime(hoje.year, hoje.month, diaEfetivo);

    if (!candidato.isBefore(hoje)) {
      return candidato;
    }

    return _avancarProximoMes(dataAtual: candidato, diaBase: dia);
  }

  DateTime _avancarProximoMes({
    required DateTime dataAtual,
    required int diaBase,
  }) {
    final ano = dataAtual.month == 12 ? dataAtual.year + 1 : dataAtual.year;
    final mes = dataAtual.month == 12 ? 1 : dataAtual.month + 1;
    final ultimoDiaMes = DateTime(ano, mes + 1, 0).day;
    final dia = diaBase > ultimoDiaMes ? ultimoDiaMes : diaBase;

    return DateTime(ano, mes, dia);
  }

  int _normalizarDia(int dia) {
    if (dia < 1) return 1;
    if (dia > 31) return 31;
    return dia;
  }

  String _normalizarFormaPagamento(String value) {
    final normalized = value.trim().toLowerCase();
    switch (normalized) {
      case 'pix':
        return 'pix';
      case 'credito':
      case 'crédito':
        return 'credito';
      case 'debito':
      case 'débito':
        return 'debito';
      case 'dinheiro':
        return 'dinheiro';
      case 'cartaoalimentacao':
      case 'cartao_alimentacao':
      case 'cartao-alimentacao':
      case 'cartao alimentacao':
      case 'cartaoalimentação':
        return 'cartaoAlimentacao';
      default:
        return 'pix';
    }
  }

  DateTime _normalizarData(DateTime data) {
    return DateTime(data.year, data.month, data.day);
  }

  DateTime? _parseDateOnly(String value) {
    if (value.isEmpty) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return null;
    return _normalizarData(parsed);
  }

  String _toDateOnly(DateTime data) {
    final ano = data.year.toString().padLeft(4, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final dia = data.day.toString().padLeft(2, '0');
    return '$ano-$mes-$dia';
  }
}
