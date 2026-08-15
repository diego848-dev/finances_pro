import '../../services/food_card_service.dart';
import '../../database/database_helper.dart';
import '../../../models/transacao_model.dart';
import '../../../repositories/categoria_repository.dart';
import '../../../repositories/credit_card_invoice_repository.dart';
import '../../../repositories/credit_card_repository.dart';
import '../../../repositories/pending_launch_repository.dart';
import '../../../repositories/recorrencia_repository.dart';
import '../../../repositories/transacao_repository.dart';
import '../models/financial_ai_models.dart';

class FinanceDataService {
  FinanceDataService({
    TransacaoRepository? transacaoRepository,
    CategoriaRepository? categoriaRepository,
    CreditCardRepository? creditCardRepository,
    CreditCardInvoiceRepository? creditCardInvoiceRepository,
    PendingLaunchRepository? pendingLaunchRepository,
    RecorrenciaRepository? recorrenciaRepository,
    FoodCardService? foodCardService,
  }) : _transacaoRepository = transacaoRepository ?? TransacaoRepository(),
       _categoriaRepository = categoriaRepository ?? CategoriaRepository(),
       _creditCardRepository = creditCardRepository ?? CreditCardRepository(),
       _creditCardInvoiceRepository =
           creditCardInvoiceRepository ?? CreditCardInvoiceRepository(),
       _pendingLaunchRepository =
           pendingLaunchRepository ?? PendingLaunchRepository(),
       _recorrenciaRepository =
           recorrenciaRepository ?? RecorrenciaRepository(),
       _foodCardService = foodCardService ?? FoodCardService();

  final TransacaoRepository _transacaoRepository;
  final CategoriaRepository _categoriaRepository;
  final CreditCardRepository _creditCardRepository;
  final CreditCardInvoiceRepository _creditCardInvoiceRepository;
  final PendingLaunchRepository _pendingLaunchRepository;
  final RecorrenciaRepository _recorrenciaRepository;
  final FoodCardService _foodCardService;

  Future<FinancialSnapshot> buildSnapshot() async {
    final now = DateTime.now();
    final monthKey = _monthKey(now);
    final prevMonthDate = DateTime(now.year, now.month - 1, 1);
    final prevMonthKey = _monthKey(prevMonthDate);

    final transacoes = await _transacaoRepository.listarTransacoes();
    final categorias = await _categoriaRepository.listar();
    final categoriaNomePorId = {
      for (final c in categorias) (c.id ?? -1): c.nome,
    };

    final transacoesParaSaldo = _filtrarTransacoesParaSaldo(transacoes);
    final saldoAtual =
        _sumByType(transacoesParaSaldo, 'Receita') -
        _sumByType(transacoesParaSaldo, 'Despesa');

    final contasAPagarList = _filtrarContasAPagar(transacoes, now);
    final contasAPagar = _sum(contasAPagarList);
    final saldoDisponivel = saldoAtual - contasAPagar;
    final proximoVencimentoConta = contasAPagarList.isEmpty
        ? ''
        : (contasAPagarList..sort((a, b) => a.data.compareTo(b.data)))
              .first
              .data;

    final receitasMes = _sum(
      transacoesParaSaldo.where(
        (t) => t.tipo == 'Receita' && _sameMonth(t.data, now),
      ),
    );

    final despesasMes = _sum(
      transacoes.where((t) => t.tipo == 'Despesa' && _sameMonth(t.data, now)),
    );

    final economiaMes = receitasMes - despesasMes;

    final receitasMesAnterior = _sum(
      transacoesParaSaldo.where(
        (t) => t.tipo == 'Receita' && _monthFromString(t.data) == prevMonthKey,
      ),
    );
    final despesasMesAnterior = _sum(
      transacoes.where(
        (t) => t.tipo == 'Despesa' && _monthFromString(t.data) == prevMonthKey,
      ),
    );
    final economiaMesAnterior = receitasMesAnterior - despesasMesAnterior;

    final mediaDespesas3Meses = _mediaDespesasUltimos3Meses(transacoes, now);

    final receitasFuturas = _sum(
      transacoesParaSaldo.where(
        (t) => t.tipo == 'Receita' && _isFutureDate(t.data, now),
      ),
    );
    final despesasFuturas = _sum(
      transacoesParaSaldo.where(
        (t) => t.tipo == 'Despesa' && _isFutureDate(t.data, now),
      ),
    );
    final saldoPrevisto = receitasFuturas - despesasFuturas;

    final resumoLimites = await _creditCardRepository.resumirLimites();
    final limiteTotal = resumoLimites['total'] ?? 0.0;
    final limiteUtilizado = resumoLimites['utilizado'] ?? 0.0;
    final limiteDisponivel = resumoLimites['disponivel'] ?? 0.0;
    final percentualUso = limiteTotal > 0
        ? (limiteUtilizado / limiteTotal)
        : 0.0;

    final cards = await _creditCardRepository.listarAtivos();
    final faturasPendentes = await _creditCardInvoiceRepository
        .listarFaturasPendentes();
    final totalFaturas = faturasPendentes.fold<double>(
      0,
      (acc, invoice) => acc + invoice.saldoDevedor,
    );
    final proximoVencimentoFatura = faturasPendentes.isEmpty
        ? ''
        : (faturasPendentes
                ..sort((a, b) => a.vencimento.compareTo(b.vencimento)))
              .first
              .vencimento;

    final valeResumo = await _foodCardService.resumoDashboard();
    final saldoValeAlimentacao = (valeResumo['saldoAtual'] as double?) ?? 0.0;
    final dataProximaRecargaVale =
        (valeResumo['dataProximaRecarga'] as String?) ?? '';

    final receitasHojeList = transacoes
        .where((t) => t.tipo == 'Receita')
        .where((t) => _sameDate(t.data, now))
        .toList();
    final receitasHoje = _sum(receitasHojeList);
    final salarioEntrouHoje = receitasHojeList.any((t) {
      final categoria = (categoriaNomePorId[t.categoriaId] ?? '').toLowerCase();
      final descricao = t.descricao.toLowerCase();
      return categoria.contains('salario') || descricao.contains('salario');
    });

    final amanha = now.add(const Duration(days: 1));
    final contasAmanha = transacoes.where((t) {
      if (t.tipo != 'Despesa') return false;
      if (t.pago) return false;
      if (t.cartaoCreditoId != null || t.foodCardId != null) return false;
      return _sameDate(t.data, amanha);
    }).toList();
    final contasVencendoAmanha = contasAmanha.map((t) => t.descricao).toList();
    final totalContasVencendoAmanha = _sum(contasAmanha);

    final diaAtual = now.day;
    final gastoMedioDiarioMes = diaAtual <= 0 ? 0.0 : despesasMes / diaAtual;
    final ultimoDiaMes = DateTime(now.year, now.month + 1, 0).day;
    final diasRestantesMes = (ultimoDiaMes - now.day) + 1;
    final podeGastarPorDia = diasRestantesMes > 0
        ? saldoDisponivel / diasRestantesMes
        : 0.0;

    int? previsaoDiasParaNegativo;
    if (saldoDisponivel > 0 && gastoMedioDiarioMes > 0) {
      final dias = (saldoDisponivel / gastoMedioDiarioMes).floor();
      if (dias <= diasRestantesMes) {
        previsaoDiasParaNegativo = dias;
      }
    }

    final despesasPorCategoriaMes = _buildCategoryExpense(
      transacoes.where((t) => t.tipo == 'Despesa' && _sameMonth(t.data, now)),
      categoriaNomePorId,
    );
    final maiorCategoria = despesasPorCategoriaMes.isEmpty
        ? null
        : (despesasPorCategoriaMes
                ..sort((a, b) => b.amount.compareTo(a.amount)))
              .first;

    final variacaoCategorias = _variacaoCategoriasMes(
      transacoes,
      categoriaNomePorId,
      currentMonthKey: monthKey,
      previousMonthKey: prevMonthKey,
    );

    final economiaPorMesAno = _economiaPorMesAno(transacoes, now);
    final pendingLaunches = await _pendingLaunchRepository.listarPendentes();
    final projectedTomorrow = _projectBalance(
      saldoDisponivel: saldoDisponivel,
      transacoes: transacoes,
      pendingLaunches: pendingLaunches,
      invoices: faturasPendentes,
      now: now,
      days: 1,
    );
    final projected7Days = _projectBalance(
      saldoDisponivel: saldoDisponivel,
      transacoes: transacoes,
      pendingLaunches: pendingLaunches,
      invoices: faturasPendentes,
      now: now,
      days: 7,
    );
    final projected15Days = _projectBalance(
      saldoDisponivel: saldoDisponivel,
      transacoes: transacoes,
      pendingLaunches: pendingLaunches,
      invoices: faturasPendentes,
      now: now,
      days: 15,
    );
    final projectedEndOfMonth = _projectBalance(
      saldoDisponivel: saldoDisponivel,
      transacoes: transacoes,
      pendingLaunches: pendingLaunches,
      invoices: faturasPendentes,
      now: now,
      days: _daysUntilMonthEnd(now),
    );

    await _recorrenciaRepository.listarAtivas();

    return FinancialSnapshot(
      generatedAt: now,
      saldoAtual: saldoAtual,
      saldoPrevisto: saldoPrevisto,
      saldoDisponivel: saldoDisponivel,
      receitasMes: receitasMes,
      receitasMesAnterior: receitasMesAnterior,
      despesasMes: despesasMes,
      despesasMesAnterior: despesasMesAnterior,
      economiaMes: economiaMes,
      economiaMesAnterior: economiaMesAnterior,
      mediaDespesas3Meses: mediaDespesas3Meses,
      contasAPagar: contasAPagar,
      quantidadeContasAPagar: contasAPagarList.length,
      proximoVencimentoConta: proximoVencimentoConta,
      totalCartoes: cards.length,
      limiteCartaoTotal: limiteTotal,
      limiteCartaoUtilizado: limiteUtilizado,
      limiteCartaoDisponivel: limiteDisponivel,
      percentualUsoLimiteCartao: percentualUso,
      totalFaturasEmAberto: totalFaturas,
      proximoVencimentoFatura: proximoVencimentoFatura,
      saldoValeAlimentacao: saldoValeAlimentacao,
      dataProximaRecargaVale: dataProximaRecargaVale,
      receitasHoje: receitasHoje,
      salarioEntrouHoje: salarioEntrouHoje,
      contasVencendoAmanha: contasVencendoAmanha,
      totalContasVencendoAmanha: totalContasVencendoAmanha,
      gastoMedioDiarioMes: gastoMedioDiarioMes,
      diasRestantesMes: diasRestantesMes,
      podeGastarPorDia: podeGastarPorDia,
      previsaoDiasParaSaldoNegativo: previsaoDiasParaNegativo,
      projectedTomorrow: projectedTomorrow,
      projected7Days: projected7Days,
      projected15Days: projected15Days,
      projectedEndOfMonth: projectedEndOfMonth,
      nextSalaryAmount: null,
      nextSalaryDate: null,
      maiorCategoriaDespesaMes: maiorCategoria,
      despesasPorCategoriaMes: despesasPorCategoriaMes,
      variacaoCategoriasMes: variacaoCategorias,
      economiaPorMesAno: economiaPorMesAno,
      metaEconomiaMensal: null,
    );
  }

  List<TransacaoModel> _filtrarTransacoesParaSaldo(
    List<TransacaoModel> transacoes,
  ) {
    final hoje = DateTime.now();
    return transacoes.where((t) {
      if (t.foodCardId != null) return false;
      if (t.cartaoCreditoId != null) return t.pago == true;
      if (t.tipo == 'Despesa') {
        final data = DateTime.tryParse(t.data);
        if (data == null) return false;
        return t.pago || !data.isAfter(hoje);
      }
      return true;
    }).toList();
  }

  List<TransacaoModel> _filtrarContasAPagar(
    List<TransacaoModel> transacoes,
    DateTime now,
  ) {
    return transacoes.where((t) {
      if (t.tipo != 'Despesa') return false;
      if (t.cartaoCreditoId != null || t.foodCardId != null) return false;
      if (t.pago || t.lancado || t.origem == 'automatico_vencimento') {
        return false;
      }
      final data = DateTime.tryParse(t.data);
      if (data == null) return false;
      return data.isAfter(now);
    }).toList();
  }

  List<CategoryExpense> _buildCategoryExpense(
    Iterable<TransacaoModel> despesas,
    Map<int, String> categoryNames,
  ) {
    final grouped = <int, double>{};
    for (final t in despesas) {
      grouped[t.categoriaId] = (grouped[t.categoriaId] ?? 0) + t.valor;
    }
    return grouped.entries
        .map(
          (entry) => CategoryExpense(
            categoryId: entry.key,
            categoryName: categoryNames[entry.key] ?? 'Categoria removida',
            amount: entry.value,
          ),
        )
        .toList();
  }

  Map<String, double> _variacaoCategoriasMes(
    List<TransacaoModel> transacoes,
    Map<int, String> categoryNames, {
    required String currentMonthKey,
    required String previousMonthKey,
  }) {
    final current = <String, double>{};
    final previous = <String, double>{};

    for (final t in transacoes) {
      if (t.tipo != 'Despesa') continue;
      final month = _monthFromString(t.data);
      final category = (categoryNames[t.categoriaId] ?? '').toLowerCase();
      if (category.isEmpty) continue;
      if (month == currentMonthKey) {
        current[category] = (current[category] ?? 0) + t.valor;
      }
      if (month == previousMonthKey) {
        previous[category] = (previous[category] ?? 0) + t.valor;
      }
    }

    final variacao = <String, double>{};
    for (final entry in current.entries) {
      final oldValue = previous[entry.key] ?? 0.0;
      if (oldValue <= 0) continue;
      final delta = ((entry.value - oldValue) / oldValue) * 100;
      variacao[entry.key] = delta;
    }
    return variacao;
  }

  Map<String, double> _economiaPorMesAno(
    List<TransacaoModel> transacoes,
    DateTime now,
  ) {
    final start = DateTime(now.year, 1, 1);
    final receitas = <String, double>{};
    final despesas = <String, double>{};

    for (final t in transacoes) {
      final data = DateTime.tryParse(t.data);
      if (data == null || data.isBefore(start)) continue;
      final key = _monthKey(data);
      if (t.tipo == 'Receita') {
        receitas[key] = (receitas[key] ?? 0) + t.valor;
      } else if (t.tipo == 'Despesa') {
        despesas[key] = (despesas[key] ?? 0) + t.valor;
      }
    }

    final output = <String, double>{};
    final months = <String>{...receitas.keys, ...despesas.keys};
    for (final month in months) {
      output[month] = (receitas[month] ?? 0) - (despesas[month] ?? 0);
    }
    return output;
  }

  double _mediaDespesasUltimos3Meses(
    List<TransacaoModel> transacoes,
    DateTime now,
  ) {
    final monthKeys = <String>[];
    for (var i = 0; i < 3; i++) {
      final m = DateTime(now.year, now.month - i, 1);
      monthKeys.add(_monthKey(m));
    }

    final sums = <String, double>{for (final key in monthKeys) key: 0.0};
    for (final t in transacoes) {
      if (t.tipo != 'Despesa') continue;
      final key = _monthFromString(t.data);
      if (!sums.containsKey(key)) continue;
      sums[key] = (sums[key] ?? 0) + t.valor;
    }

    final total = sums.values.fold<double>(0, (a, b) => a + b);
    return total / monthKeys.length;
  }

  double _projectBalance({
    required double saldoDisponivel,
    required List<TransacaoModel> transacoes,
    required List<dynamic> pendingLaunches,
    required List<dynamic> invoices,
    required DateTime now,
    required int days,
  }) {
    final finalDate = now.add(Duration(days: days));
    var futureIncome = 0.0;
    var futureExpense = 0.0;

    for (final t in transacoes) {
      final data = DateTime.tryParse(t.data);
      if (data == null) continue;
      if (data.isBefore(now.add(const Duration(days: 1))) ||
          data.isAfter(finalDate)) {
        continue;
      }
      if (t.tipo == 'Receita') {
        futureIncome += t.valor;
      } else if (t.tipo == 'Despesa') {
        futureExpense += t.valor;
      }
    }

    for (final row in pendingLaunches) {
      DateTime? date;
      double amount = 0.0;
      if (row is Map<String, dynamic>) {
        date = DateTime.tryParse(row['transactionDate'] as String? ?? '');
        amount = _parseDouble(row['amount']);
      } else {
        try {
          date = DateTime.tryParse(row.transactionDate as String);
          amount = row.amount as double? ?? 0.0;
        } catch (_) {
          continue;
        }
      }
      if (date == null) continue;
      if (date.isBefore(now.add(const Duration(days: 1))) ||
          date.isAfter(finalDate)) {
        continue;
      }
      futureExpense += amount;
    }

    for (final row in invoices) {
      DateTime? date;
      double amount = 0.0;
      String status = '';
      if (row is Map<String, dynamic>) {
        date = DateTime.tryParse(row['vencimento'] as String? ?? '');
        amount = _parseDouble(row['valorTotal']);
        status = (row['status'] as String?)?.toLowerCase() ?? '';
      } else {
        try {
          date = DateTime.tryParse(row.vencimento as String);
          amount = row.valorTotal as double? ?? 0.0;
          status = (row.status as String?)?.toLowerCase() ?? '';
        } catch (_) {
          continue;
        }
      }
      if (date == null || status == 'paga' || status == 'rolada') continue;
      if (date.isBefore(now.add(const Duration(days: 1))) ||
          date.isAfter(finalDate)) {
        continue;
      }
      futureExpense += amount;
    }

    return saldoDisponivel + futureIncome - futureExpense;
  }

  double _sumByType(List<TransacaoModel> transacoes, String type) {
    return transacoes
        .where((t) => t.tipo == type)
        .fold<double>(0, (acc, t) => acc + t.valor);
  }

  double _sum(Iterable<TransacaoModel> list) {
    return list.fold<double>(0, (acc, t) => acc + t.valor);
  }

  bool _sameMonth(String date, DateTime now) {
    final parsed = DateTime.tryParse(date);
    if (parsed == null) return false;
    return parsed.year == now.year && parsed.month == now.month;
  }

  int _daysUntilMonthEnd(DateTime now) {
    final lastDay = DateTime(now.year, now.month + 1, 0).day;
    return lastDay - now.day;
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

  bool _sameDate(String date, DateTime target) {
    final parsed = DateTime.tryParse(date);
    if (parsed == null) return false;
    return parsed.year == target.year &&
        parsed.month == target.month &&
        parsed.day == target.day;
  }

  bool _isFutureDate(String date, DateTime now) {
    final parsed = DateTime.tryParse(date);
    if (parsed == null) return false;
    return parsed.isAfter(now);
  }

  String _monthFromString(String date) {
    final parsed = DateTime.tryParse(date);
    if (parsed == null) return '';
    return _monthKey(parsed);
  }

  String _monthKey(DateTime value) {
    return '${value.year}-${value.month.toString().padLeft(2, '0')}';
  }

  Future<Map<String, dynamic>> buildFullDatabaseContext() async {
    final db = await DatabaseHelper.instance.database;
    final generatedAt = DateTime.now();

    final tableRows = await db.rawQuery('''
      SELECT name
      FROM sqlite_master
      WHERE type = 'table'
        AND name NOT LIKE 'sqlite_%'
        AND name != 'android_metadata'
      ORDER BY name
    ''');

    final tableNames = tableRows
        .map((row) => (row['name'] as String? ?? '').trim())
        .where((name) => name.isNotEmpty)
        .toList();

    final tables = <String, dynamic>{};

    for (final tableName in tableNames) {
      final countResult = await db.rawQuery(
        'SELECT COUNT(*) AS total FROM $tableName',
      );
      final rowCount = (countResult.first['total'] as num?)?.toInt() ?? 0;

      final columns = await db.rawQuery('PRAGMA table_info($tableName)');
      final columnNames = columns
          .map((column) => (column['name'] as String? ?? '').trim())
          .where((name) => name.isNotEmpty)
          .toList();

      final rows = await db.query(tableName);
      tables[tableName] = {
        'rowCount': rowCount,
        'columns': columnNames,
        'rows': rows,
      };
    }

    return {
      'generatedAt': generatedAt.toIso8601String(),
      'tableCount': tableNames.length,
      'tables': tables,
    };
  }
}
