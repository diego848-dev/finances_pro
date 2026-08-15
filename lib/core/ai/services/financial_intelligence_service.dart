import '../models/financial_ai_models.dart';
import 'finance_data_service.dart';
import '../../../repositories/credit_card_invoice_repository.dart';
import '../../../repositories/parcelamento_repository.dart';
import '../../../repositories/pending_launch_repository.dart';
import '../../../repositories/recorrencia_repository.dart';

class FinancialIntelligenceService {
  FinancialIntelligenceService({
    FinanceDataService? dataService,
    PendingLaunchRepository? pendingLaunchRepository,
    RecorrenciaRepository? recorrenciaRepository,
    ParcelamentoRepository? parcelamentoRepository,
    CreditCardInvoiceRepository? creditCardInvoiceRepository,
  }) : _dataService = dataService ?? FinanceDataService(),
       _pendingLaunchRepository =
           pendingLaunchRepository ?? PendingLaunchRepository(),
       _recorrenciaRepository =
           recorrenciaRepository ?? RecorrenciaRepository(),
       _parcelamentoRepository =
           parcelamentoRepository ?? ParcelamentoRepository(),
       _creditCardInvoiceRepository =
           creditCardInvoiceRepository ?? CreditCardInvoiceRepository();

  final FinanceDataService _dataService;
  final PendingLaunchRepository _pendingLaunchRepository;
  final RecorrenciaRepository _recorrenciaRepository;
  final ParcelamentoRepository _parcelamentoRepository;
  final CreditCardInvoiceRepository _creditCardInvoiceRepository;

  Future<FinancialSnapshot> buildSnapshot() async {
    return _dataService.buildSnapshot();
  }

  Future<Map<String, dynamic>> buildRichFinancialContext() async {
    final now = DateTime.now();
    final snapshot = await buildSnapshot();
    final fullDatabaseContext = await _dataService.buildFullDatabaseContext();
    final pendingLaunches = await _pendingLaunchRepository.listarPendentes();
    final activeRecurrences = await _recorrenciaRepository.listarAtivas();
    final activeParcelamentos = await _parcelamentoRepository.listarAtivos();
    final pendingInvoices = await _creditCardInvoiceRepository
        .listarFaturasPendentes();
    final forecasts = _buildForecasts(snapshot, fullDatabaseContext, now);
    final salaryEstimate = _estimateNextSalary(fullDatabaseContext, now);
    final recommendations = _buildRecommendations(snapshot);

    return {
      'generatedAt': now.toIso8601String(),
      'snapshot': _snapshotToMap(snapshot),
      'forecast': forecasts,
      'salaryEstimate': salaryEstimate,
      'recommendations': recommendations,
      'pendingLaunches': pendingLaunches.map((e) => e.toMap()).toList(),
      'activeRecurrences': activeRecurrences.map((e) => e.toMap()).toList(),
      'activeParcelamentos': activeParcelamentos.map((e) => e.toMap()).toList(),
      'pendingInvoices': pendingInvoices.map((e) => e.toMap()).toList(),
      'bancoDadosCompleto': fullDatabaseContext,
    };
  }

  Map<String, dynamic> _snapshotToMap(FinancialSnapshot snapshot) {
    return {
      'generatedAt': snapshot.generatedAt.toIso8601String(),
      'saldoAtual': snapshot.saldoAtual,
      'saldoPrevisto': snapshot.saldoPrevisto,
      'saldoDisponivel': snapshot.saldoDisponivel,
      'receitasMes': snapshot.receitasMes,
      'receitasMesAnterior': snapshot.receitasMesAnterior,
      'despesasMes': snapshot.despesasMes,
      'despesasMesAnterior': snapshot.despesasMesAnterior,
      'economiaMes': snapshot.economiaMes,
      'economiaMesAnterior': snapshot.economiaMesAnterior,
      'mediaDespesas3Meses': snapshot.mediaDespesas3Meses,
      'contasAPagar': snapshot.contasAPagar,
      'quantidadeContasAPagar': snapshot.quantidadeContasAPagar,
      'proximoVencimentoConta': snapshot.proximoVencimentoConta,
      'totalCartoes': snapshot.totalCartoes,
      'limiteCartaoTotal': snapshot.limiteCartaoTotal,
      'limiteCartaoUtilizado': snapshot.limiteCartaoUtilizado,
      'limiteCartaoDisponivel': snapshot.limiteCartaoDisponivel,
      'percentualUsoLimiteCartao': snapshot.percentualUsoLimiteCartao,
      'totalFaturasEmAberto': snapshot.totalFaturasEmAberto,
      'proximoVencimentoFatura': snapshot.proximoVencimentoFatura,
      'saldoValeAlimentacao': snapshot.saldoValeAlimentacao,
      'dataProximaRecargaVale': snapshot.dataProximaRecargaVale,
      'receitasHoje': snapshot.receitasHoje,
      'salarioEntrouHoje': snapshot.salarioEntrouHoje,
      'contasVencendoAmanha': snapshot.contasVencendoAmanha,
      'totalContasVencendoAmanha': snapshot.totalContasVencendoAmanha,
      'gastoMedioDiarioMes': snapshot.gastoMedioDiarioMes,
      'diasRestantesMes': snapshot.diasRestantesMes,
      'podeGastarPorDia': snapshot.podeGastarPorDia,
      'previsaoDiasParaSaldoNegativo': snapshot.previsaoDiasParaSaldoNegativo,
      'maiorCategoriaDespesaMes': snapshot.maiorCategoriaDespesaMes == null
          ? null
          : {
              'nome': snapshot.maiorCategoriaDespesaMes!.categoryName,
              'valor': snapshot.maiorCategoriaDespesaMes!.amount,
            },
      'variacaoCategoriasMes': snapshot.variacaoCategoriasMes,
      'economiaPorMesAno': snapshot.economiaPorMesAno,
      'metaEconomiaMensal': snapshot.metaEconomiaMensal,
    };
  }

  Map<String, dynamic> _buildForecasts(
    FinancialSnapshot snapshot,
    Map<String, dynamic> fullDatabaseContext,
    DateTime now,
  ) {
    return {
      'amanha': _projectBalance(snapshot, fullDatabaseContext, now, 1),
      'seteDias': _projectBalance(snapshot, fullDatabaseContext, now, 7),
      'quinzeDias': _projectBalance(snapshot, fullDatabaseContext, now, 15),
      'fimDoMes': _projectBalance(
        snapshot,
        fullDatabaseContext,
        now,
        _daysUntilMonthEnd(now),
      ),
      'saldoPrevisto': snapshot.saldoPrevisto,
    };
  }

  Map<String, dynamic>? _estimateNextSalary(
    Map<String, dynamic> fullDatabaseContext,
    DateTime now,
  ) {
    final transacoes = _extractRows(fullDatabaseContext, 'transacoes');
    final salaryRows = transacoes.where(_isSalaryTransaction).toList();
    if (salaryRows.length < 2) return null;

    salaryRows.sort((a, b) {
      final dateA = _parseDate(a['data'] as String?);
      final dateB = _parseDate(b['data'] as String?);
      if (dateA == null || dateB == null) return 0;
      return dateA.compareTo(dateB);
    });

    final latest = salaryRows.last;
    final latestDate = _parseDate(latest['data'] as String?);
    if (latestDate == null) return null;

    final previous = salaryRows.reversed.skip(1).first;
    final previousDate = _parseDate(previous['data'] as String?);
    if (previousDate == null) return null;

    final diff = latestDate.difference(previousDate).inDays;
    if (diff <= 0 || diff > 60) return null;

    final expectedDate = latestDate.add(Duration(days: diff));
    final amount = _parseDouble(latest['valor']);
    if (expectedDate.isBefore(now)) return null;

    return {
      'data': _toDateOnly(expectedDate),
      'valor': amount,
      'obs': 'Estimativa baseada em entradas de salário recentes.',
    };
  }

  double _projectBalance(
    FinancialSnapshot snapshot,
    Map<String, dynamic> fullDatabaseContext,
    DateTime now,
    int days,
  ) {
    final finalDate = now.add(Duration(days: days));
    final futureTransactions = _extractRows(fullDatabaseContext, 'transacoes')
        .where((row) {
          final date = _parseDate(row['data'] as String?);
          if (date == null) return false;
          return !date.isBefore(now.add(const Duration(days: 1))) &&
              !date.isAfter(finalDate);
        });

    var futureIncome = 0.0;
    var futureExpense = 0.0;
    for (final row in futureTransactions) {
      final valor = _parseDouble(row['valor']);
      final tipo = (row['tipo'] as String?)?.toLowerCase() ?? '';
      if (tipo == 'receita') {
        futureIncome += valor;
      } else if (tipo == 'despesa') {
        futureExpense += valor;
      }
    }

    final futurePending = _extractRows(fullDatabaseContext, 'pending_launches')
        .where((row) {
          final date = _parseDate(row['transactionDate'] as String?);
          if (date == null) return false;
          return !date.isBefore(now.add(const Duration(days: 1))) &&
              !date.isAfter(finalDate);
        });
    for (final row in futurePending) {
      futureExpense += _parseDouble(row['amount']);
    }

    final futureInvoices =
        _extractRows(fullDatabaseContext, 'credit_card_invoices').where((row) {
          final date = _parseDate(row['vencimento'] as String?);
          if (date == null) return false;
          final status = (row['status'] as String?)?.toLowerCase() ?? '';
          return status != 'paga' &&
              status != 'rolada' &&
              !date.isBefore(now.add(const Duration(days: 1))) &&
              !date.isAfter(finalDate);
        });
    for (final row in futureInvoices) {
      futureExpense += _parseDouble(row['valorTotal']);
    }

    return snapshot.saldoDisponivel + futureIncome - futureExpense;
  }

  List<Map<String, dynamic>> _extractRows(
    Map<String, dynamic> fullDatabaseContext,
    String tableName,
  ) {
    final tables = fullDatabaseContext['tables'];
    if (tables is! Map<String, dynamic>) return const [];
    final tableData = tables[tableName];
    if (tableData is! Map<String, dynamic>) return const [];
    final rows = tableData['rows'];
    if (rows is! List) return const [];
    return rows.whereType<Map<String, dynamic>>().toList();
  }

  bool _isSalaryTransaction(Map<String, dynamic> row) {
    final descricao = (row['descricao'] as String?)?.toLowerCase() ?? '';
    final tipo = (row['tipo'] as String?)?.toLowerCase() ?? '';
    return tipo == 'receita' &&
        (descricao.contains('salario') ||
            descricao.contains('payroll') ||
            descricao.contains('pagamento') ||
            descricao.contains('receita'));
  }

  double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      return double.tryParse(value.replaceAll(',', '.')) ?? 0.0;
    }
    return 0.0;
  }

  DateTime? _parseDate(String? value) {
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  int _daysUntilMonthEnd(DateTime now) {
    final lastDay = DateTime(now.year, now.month + 1, 0).day;
    return lastDay - now.day;
  }

  String _toDateOnly(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  List<Map<String, dynamic>> _buildRecommendations(FinancialSnapshot snapshot) {
    final recommendations = <Map<String, dynamic>>[];

    if (snapshot.saldoDisponivel < 0) {
      recommendations.add({
        'type': 'prioridade',
        'message':
            'Seu saldo disponível está negativo. Priorize pagamento de despesas essenciais e suspenda novas compras até ajustar o caixa.',
      });
    }

    if (snapshot.percentualUsoLimiteCartao >= 0.8) {
      recommendations.add({
        'type': 'cartao',
        'message':
            'Use menos o cartão de crédito. Pague faturas em aberto e evite ampliar o limite utilizado.',
      });
    }

    if (snapshot.saldoValeAlimentacao > 0) {
      recommendations.add({
        'type': 'valeAlimentacao',
        'message':
            'Se possível, utilize o vale-alimentação antes de gastar o saldo em conta para preservar caixa.',
      });
    }

    if (snapshot.despesasMes > snapshot.receitasMes) {
      recommendations.add({
        'type': 'economia',
        'message':
            'Controle as despesas variáveis; seu gasto do mês está acima da receita.',
      });
    }

    if (snapshot.contasAPagar > 0) {
      recommendations.add({
        'type': 'contas',
        'message':
            'Reserve caixa para as contas a pagar próximas e evite atrasos que podem gerar juros.',
      });
    }

    if (recommendations.isEmpty) {
      recommendations.add({
        'type': 'manter',
        'message':
            'Sua situação está estável. Continue monitorando receitas e despesas para preservar a saúde financeira.',
      });
    }

    return recommendations;
  }
}
