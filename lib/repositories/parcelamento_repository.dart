import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/pending_launch_model.dart';
import '../models/parcelamento_model.dart';
import 'pending_launch_repository.dart';
import 'transacao_repository.dart';

class ParcelamentoRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;
  final PendingLaunchRepository _pendingLaunchRepository =
      PendingLaunchRepository();

  Future<int> inserir(ParcelamentoModel parcelamento) async {
    final Database db = await _databaseHelper.database;
    final parcelamentoPronto = _prepararParaPersistencia(parcelamento);

    final id = await db.insert(
      'parcelamentos',
      parcelamentoPronto.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    DatabaseHelper.instance.notifyChange();
    return id;
  }

  Future<int> editar(ParcelamentoModel parcelamento) async {
    final Database db = await _databaseHelper.database;
    final parcelamentoPronto = _prepararParaPersistencia(parcelamento);

    final updated = await db.update(
      'parcelamentos',
      parcelamentoPronto.toMap(),
      where: 'id = ?',
      whereArgs: [parcelamento.id],
    );
    DatabaseHelper.instance.notifyChange();
    return updated;
  }

  Future<int> excluir(int id) async {
    final Database db = await _databaseHelper.database;

    final removed = await db.delete(
      'parcelamentos',
      where: 'id = ?',
      whereArgs: [id],
    );
    DatabaseHelper.instance.notifyChange();
    return removed;
  }

  Future<List<ParcelamentoModel>> listar() async {
    final Database db = await _databaseHelper.database;

    final maps = await db.query(
      'parcelamentos',
      orderBy: 'encerrado ASC, proximaParcela ASC, descricao ASC',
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
      {'ativa': 1, 'ativo': 1, 'encerrado': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> desativar(int id) async {
    final Database db = await _databaseHelper.database;

    return await db.update(
      'parcelamentos',
      {'ativa': 0, 'ativo': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<ParcelamentoModel>> listarAtivos() async {
    final Database db = await _databaseHelper.database;

    final maps = await db.query(
      'parcelamentos',
      where: 'ativa = ? AND encerrado = ?',
      whereArgs: [1, 0],
      orderBy: 'proximaParcela ASC, descricao ASC',
    );

    return maps.map((map) => ParcelamentoModel.fromMap(map)).toList();
  }

  /// Gera avisos de parcelas pendentes até a data atual, sem duplicidade.
  /// Retorna o número de pendências criadas.
  Future<int> processarParcelamentos() async {
    final transacaoRepository = TransacaoRepository();
    final Database db = await _databaseHelper.database;
    final hoje = _normalizarData(DateTime.now());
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
        if (!atual.ativa || atual.encerrado) return;

        final diaBase = _normalizarDia(atual.dia);
        final totalParcelas = atual.totalParcelas <= 0
            ? 1
            : atual.totalParcelas;
        var parcelaAtual = atual.parcelaAtual < 0 ? 0 : atual.parcelaAtual;
        var proximaParcela =
            _parseDateOnly(atual.proximaParcela) ??
            _parseDateOnly(atual.dataPrimeiraParcela) ??
            _calcularPrimeiraExecucao(dia: diaBase, referencia: hoje);

        int protecaoLoop = 0;

        while (!proximaParcela.isAfter(hoje) && parcelaAtual < totalParcelas) {
          final dataReferencia = _toDateOnly(proximaParcela);
          final numeroParcela = parcelaAtual + 1;

          final existe = await transacaoRepository
              .existeTransacaoAutomaticaNaData(
                txn,
                origem: 'parcelamento',
                descricao: atual.descricao,
                categoriaId: atual.categoriaId,
                tipo: atual.tipo,
                dataReferencia: dataReferencia,
                valor: atual.valorParcela,
              );

          final existePendente = await _pendingLaunchRepository
              .existePendenteComExecutor(
                txn,
                sourceType: PendingLaunchSourceType.installment,
                sourceId: id,
                transactionDate: dataReferencia,
                installmentNumber: numeroParcela,
              );

          if (!existe && !existePendente) {
            await _pendingLaunchRepository.inserirComExecutor(
              txn,
              PendingLaunchModel(
                sourceType: PendingLaunchSourceType.installment,
                status: PendingLaunchStatus.queued,
                sourceId: id,
                description: atual.descricao,
                amount: atual.valorParcela,
                transactionDate: dataReferencia,
                categoryId: atual.categoriaId,
                transactionType: atual.tipo,
                paymentMethod: atual.formaPagamento,
                creditCardId: atual.cartaoCreditoId,
                installmentNumber: numeroParcela,
                installmentTotal: totalParcelas,
                createdAt: DateTime.now(),
              ),
            );

            geradas++;
          }

          parcelaAtual++;
          proximaParcela = _avancarProximoMes(
            dataAtual: proximaParcela,
            diaBase: diaBase,
          );

          protecaoLoop++;
          if (protecaoLoop > 240) {
            break;
          }
        }

        final encerrado = parcelaAtual >= totalParcelas;
        await txn.update(
          'parcelamentos',
          {
            'parcelaAtual': parcelaAtual,
            'proximaParcela': _toDateOnly(proximaParcela),
            'dia': diaBase,
            'encerrado': encerrado ? 1 : 0,
            'ativa': encerrado ? 0 : 1,
            'ativo': encerrado ? 0 : 1,
          },
          where: 'id = ?',
          whereArgs: [id],
        );
      });
    }

    return geradas;
  }

  ParcelamentoModel _prepararParaPersistencia(ParcelamentoModel parcelamento) {
    final diaBase = _normalizarDia(parcelamento.dia);
    final referencia = _normalizarData(DateTime.now());
    final primeiraParcela =
        _parseDateOnly(parcelamento.dataPrimeiraParcela) ??
        _calcularPrimeiraExecucao(dia: diaBase, referencia: referencia);
    final proximaParcela =
        _parseDateOnly(parcelamento.proximaParcela) ?? primeiraParcela;
    final totalParcelas = parcelamento.totalParcelas <= 0
        ? 1
        : parcelamento.totalParcelas;
    final parcelaAtual = parcelamento.parcelaAtual < 0
        ? 0
        : parcelamento.parcelaAtual;
    final encerrado = parcelaAtual >= totalParcelas || parcelamento.encerrado;
    final ativa = !encerrado && parcelamento.ativa;

    return parcelamento.copyWith(
      dia: diaBase,
      totalParcelas: totalParcelas,
      parcelaAtual: parcelaAtual,
      formaPagamento: _normalizarFormaPagamento(parcelamento.formaPagamento),
      ativa: ativa,
      encerrado: encerrado,
      dataPrimeiraParcela: _toDateOnly(primeiraParcela),
      proximaParcela: _toDateOnly(proximaParcela),
      criadoEm: parcelamento.criadoEm.isEmpty
          ? DateTime.now().toIso8601String()
          : parcelamento.criadoEm,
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
