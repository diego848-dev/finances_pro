import 'package:finances_pro/core/database/database_helper.dart';
import 'package:finances_pro/models/pending_launch_model.dart';
import 'package:finances_pro/models/recorrencia_model.dart';
import 'package:finances_pro/repositories/pending_launch_repository.dart';
import 'package:finances_pro/repositories/recorrencia_repository.dart';
import 'package:finances_pro/repositories/transacao_repository.dart';
import 'package:finances_pro/viewmodels/pending_launch_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final recorrenciaRepository = RecorrenciaRepository();
  final pendingRepository = PendingLaunchRepository();
  final transacaoRepository = TransacaoRepository();

  Future<void> resetDb() async {
    final db = await DatabaseHelper.instance.database;
    await db.execute('DELETE FROM pending_launches');
    await db.execute('DELETE FROM transacoes');
    await db.execute('DELETE FROM recorrencias');
  }

  setUp(() async {
    await resetDb();
  });

  test(
    'recorrencia vencida gera apenas pendencia e nao gera transacao',
    () async {
      final hoje = DateTime.now();
      final hojeStr = _toDateOnly(hoje);

      await recorrenciaRepository.inserir(
        RecorrenciaModel(
          descricao: 'Plano de internet',
          valor: 99.9,
          categoriaId: 1,
          tipo: 'Despesa',
          formaPagamento: 'pix',
          dia: hoje.day,
          dataPrimeiraExecucao: hojeStr,
          proximaExecucao: hojeStr,
          criadoEm: DateTime.now().toIso8601String(),
        ),
      );

      final geradas = await recorrenciaRepository.processarRecorrencias();
      final pendencias = await pendingRepository.listarPendentes();
      final transacoes = await transacaoRepository.listarTransacoes();

      expect(geradas, 1);
      expect(pendencias.length, 1);
      expect(transacoes, isEmpty);
    },
  );

  test('nao duplica pendencia nem transacao em reprocessamento', () async {
    final hoje = DateTime.now();
    final hojeStr = _toDateOnly(hoje);

    await recorrenciaRepository.inserir(
      RecorrenciaModel(
        descricao: 'Streaming',
        valor: 39.9,
        categoriaId: 1,
        tipo: 'Despesa',
        formaPagamento: 'pix',
        dia: hoje.day,
        dataPrimeiraExecucao: hojeStr,
        proximaExecucao: hojeStr,
        criadoEm: DateTime.now().toIso8601String(),
      ),
    );

    await recorrenciaRepository.processarRecorrencias();
    await recorrenciaRepository.processarRecorrencias();

    final pendencias = await pendingRepository.listarPendentes();
    final transacoes = await transacaoRepository.listarTransacoes();

    expect(pendencias.length, 1);
    expect(transacoes, isEmpty);
  });

  test('recorrencia para amanha nao gera pendencia hoje', () async {
    final amanha = DateTime.now().add(const Duration(days: 1));
    final amanhaStr = _toDateOnly(amanha);

    await recorrenciaRepository.inserir(
      RecorrenciaModel(
        descricao: 'Aplicativo premium',
        valor: 14.9,
        categoriaId: 1,
        tipo: 'Despesa',
        formaPagamento: 'pix',
        dia: amanha.day,
        dataPrimeiraExecucao: amanhaStr,
        proximaExecucao: amanhaStr,
        criadoEm: DateTime.now().toIso8601String(),
      ),
    );

    final geradas = await recorrenciaRepository.processarRecorrencias();
    final pendencias = await pendingRepository.listarPendentes();

    expect(geradas, 0);
    expect(pendencias, isEmpty);
  });

  test('ordena pendencias por atraso, hoje, amanha e futuras', () async {
    final baseNow = DateTime(2026, 8, 2, 10, 0);

    await pendingRepository.inserir(
      PendingLaunchModel(
        sourceType: PendingLaunchSourceType.recurring,
        status: PendingLaunchStatus.queued,
        sourceId: 1,
        description: 'Futura',
        amount: 1,
        transactionDate: '2026-08-10',
        categoryId: 1,
        transactionType: 'Despesa',
        paymentMethod: 'pix',
        createdAt: baseNow,
      ),
    );

    await pendingRepository.inserir(
      PendingLaunchModel(
        sourceType: PendingLaunchSourceType.recurring,
        status: PendingLaunchStatus.queued,
        sourceId: 2,
        description: 'Hoje',
        amount: 1,
        transactionDate: '2026-08-02',
        categoryId: 1,
        transactionType: 'Despesa',
        paymentMethod: 'pix',
        createdAt: baseNow,
      ),
    );

    await pendingRepository.inserir(
      PendingLaunchModel(
        sourceType: PendingLaunchSourceType.recurring,
        status: PendingLaunchStatus.queued,
        sourceId: 3,
        description: 'Atrasada',
        amount: 1,
        transactionDate: '2026-08-01',
        categoryId: 1,
        transactionType: 'Despesa',
        paymentMethod: 'pix',
        createdAt: baseNow,
      ),
    );

    await pendingRepository.inserir(
      PendingLaunchModel(
        sourceType: PendingLaunchSourceType.recurring,
        status: PendingLaunchStatus.queued,
        sourceId: 4,
        description: 'Amanha',
        amount: 1,
        transactionDate: '2026-08-03',
        categoryId: 1,
        transactionType: 'Despesa',
        paymentMethod: 'pix',
        createdAt: baseNow,
      ),
    );

    final vm = PendingLaunchViewModel(nowProvider: () => baseNow);
    await vm.carregarPendencias();

    final orderedNames = vm.pendingLaunches.map((e) => e.description).toList();
    expect(orderedNames, ['Atrasada', 'Hoje', 'Amanha', 'Futura']);
  });

  test(
    'mais tarde reagenda para o proximo dia quando ultrapassa meia-noite',
    () async {
      final baseNow = DateTime(2026, 8, 2, 22, 30);

      await pendingRepository.inserir(
        PendingLaunchModel(
          sourceType: PendingLaunchSourceType.recurring,
          status: PendingLaunchStatus.queued,
          sourceId: 10,
          description: 'Conta de luz',
          amount: 210,
          transactionDate: '2026-08-02',
          categoryId: 1,
          transactionType: 'Despesa',
          paymentMethod: 'pix',
          createdAt: baseNow,
        ),
      );

      final vm = PendingLaunchViewModel(nowProvider: () => baseNow);
      await vm.carregarPendencias();
      await vm.adiarAvisoAtivo();

      final pendencias = await pendingRepository.listarPendentes();
      final aviso = pendencias.first;

      expect(aviso.status, PendingLaunchStatus.deferred);
      expect(aviso.deferredAt, isNotNull);
      expect(aviso.remindAt, isNotNull);
      expect(aviso.remindAt!.year, 2026);
      expect(aviso.remindAt!.month, 8);
      expect(aviso.remindAt!.day, 3);
      expect(aviso.remindAt!.hour, 8);
      expect(aviso.remindAt!.minute, 0);
    },
  );
}

String _toDateOnly(DateTime data) {
  final ano = data.year.toString().padLeft(4, '0');
  final mes = data.month.toString().padLeft(2, '0');
  final dia = data.day.toString().padLeft(2, '0');
  return '$ano-$mes-$dia';
}
