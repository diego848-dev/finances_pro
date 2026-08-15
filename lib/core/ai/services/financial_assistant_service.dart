import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/financial_ai_models.dart';
import '../providers/ai_provider.dart';
import '../providers/hybrid_financial_ai_provider.dart';
import 'ai_context_builder.dart';
import 'finance_data_service.dart';
import 'financial_intelligence_service.dart';

class FinancialAssistantService {
  FinancialAssistantService({
    FinanceDataService? dataService,
    FinancialIntelligenceService? intelligenceService,
    AIContextBuilder? contextBuilder,
    this._provider,
    Duration? refreshInterval,
  }) : _intelligenceService =
           intelligenceService ??
           FinancialIntelligenceService(
             dataService: dataService ?? FinanceDataService(),
           ),
       _contextBuilder = contextBuilder ?? AIContextBuilder(),
       _refreshInterval = refreshInterval ?? const Duration(seconds: 8),
       _hybridProvider = _provider == null ? HybridFinancialAIProvider() : null;

  static const String _historyKey = 'ai_assistant_history_v1';
  static const String _smartTipsKey = 'ai_assistant_smart_tips_v2';
  static const String _smartTipsFingerprintKey =
      'ai_assistant_smart_tips_fp_v2';
  static const String _smartTipsUpdatedAtKey = 'ai_assistant_smart_tips_at_v2';
  static const String _onlineEnabledKey = 'ai_assistant_online_enabled_v1';
  static const String _wishListKey = 'ai_assistant_wishlist_v1';
  static const String _shortTermGoalKey = 'ai_assistant_goal_short_v1';
  static const String _longTermGoalKey = 'ai_assistant_goal_long_v1';

  final FinancialIntelligenceService _intelligenceService;
  final AIContextBuilder _contextBuilder;
  final AIProvider? _provider;
  final Duration _refreshInterval;

  final HybridFinancialAIProvider? _hybridProvider;

  /// Obter o provider a ser usado (híbrido ou custom)
  AIProvider get _activeProvider {
    return _provider ?? _hybridProvider!;
  }

  /// Obter status de conexão (se usando provider híbrido)
  AIConnectionStatus? get connectionStatus {
    if (_hybridProvider != null) {
      return _hybridProvider.connectionStatus;
    }
    return null;
  }

  /// Inicializar o serviço (conectar ao OpenAI se disponível)
  Future<void> initialize() async {
    if (_hybridProvider != null) {
      final onlineEnabled = await isOnlineEnabled();
      _hybridProvider.setOnlineEnabled(onlineEnabled);
      await _hybridProvider.initialize();
    }
  }

  Future<bool> isOnlineEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onlineEnabledKey) ?? true;
  }

  Future<void> setOnlineEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onlineEnabledKey, value);
    if (_hybridProvider != null) {
      _hybridProvider.setOnlineEnabled(value);
      await _hybridProvider.initialize();
    }
  }

  Future<void> savePlanningData({
    required List<String> wishList,
    double? shortTermGoal,
    double? longTermGoal,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_wishListKey, wishList);

    if (shortTermGoal == null) {
      await prefs.remove(_shortTermGoalKey);
    } else {
      await prefs.setDouble(_shortTermGoalKey, shortTermGoal);
    }

    if (longTermGoal == null) {
      await prefs.remove(_longTermGoalKey);
    } else {
      await prefs.setDouble(_longTermGoalKey, longTermGoal);
    }
  }

  Future<({List<String> wishList, double? shortTermGoal, double? longTermGoal})>
  loadPlanningData() async {
    final prefs = await SharedPreferences.getInstance();
    return (
      wishList: prefs.getStringList(_wishListKey) ?? <String>[],
      shortTermGoal: prefs.getDouble(_shortTermGoalKey),
      longTermGoal: prefs.getDouble(_longTermGoalKey),
    );
  }

  Future<List<AIChatMessage>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null || raw.isEmpty) return const [];

    try {
      return AIChatMessage.decodeList(raw);
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveHistory(List<AIChatMessage> messages) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_historyKey, AIChatMessage.encodeList(messages));
  }

  Future<AISmartTipsState?> loadCachedSmartTips() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_smartTipsKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return AISmartTipsState.fromMap(map);
    } catch (_) {
      return null;
    }
  }

  Future<AIReply> ask({
    required String userMessage,
    required List<AIChatMessage> history,
  }) async {
    final richContext = await _intelligenceService.buildRichFinancialContext();
    final snapshot = await _intelligenceService.buildSnapshot();
    final fullDatabaseContext =
        richContext['bancoDadosCompleto'] as Map<String, dynamic>;
    final baseContext = _contextBuilder.build(snapshot);
    final context = await _buildAugmentedContext(
      baseContext,
      fullDatabaseContext,
      richContext,
    );
    return _activeProvider.reply(
      userMessage: userMessage,
      context: context,
      history: history,
    );
  }

  Future<AISmartTipsState> refreshSmartTips({bool force = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final richContext = await _intelligenceService.buildRichFinancialContext();
    final snapshot = await _intelligenceService.buildSnapshot();
    final fullDatabaseContext =
        richContext['bancoDadosCompleto'] as Map<String, dynamic>;
    final context = await _buildAugmentedContext(
      _contextBuilder.build(snapshot),
      fullDatabaseContext,
      richContext,
    );
    final fingerprint = _buildTipsFingerprint(snapshot, fullDatabaseContext);

    final lastFingerprint = prefs.getString(_smartTipsFingerprintKey);
    final lastUpdatedRaw = prefs.getString(_smartTipsUpdatedAtKey);
    final lastUpdated = lastUpdatedRaw == null
        ? null
        : DateTime.tryParse(lastUpdatedRaw);

    final now = DateTime.now();
    final hasIntervalElapsed =
        lastUpdated == null || now.difference(lastUpdated) >= _refreshInterval;
    final hasRelevantChange = fingerprint != lastFingerprint;
    final shouldAnalyze = force || hasRelevantChange || hasIntervalElapsed;
    if (!shouldAnalyze) {
      final cached = await loadCachedSmartTips();
      if (cached != null) return cached;
    }

    final tips = _buildSmartTips(context, fullDatabaseContext);
    final state = AISmartTipsState(
      tips: tips,
      generatedAt: now,
      fingerprint: fingerprint,
    );

    await prefs.setString(_smartTipsKey, jsonEncode(state.toMap()));
    await prefs.setString(_smartTipsFingerprintKey, fingerprint);
    await prefs.setString(_smartTipsUpdatedAtKey, now.toIso8601String());

    return state;
  }

  String _buildTipsFingerprint(
    FinancialSnapshot snapshot,
    Map<String, dynamic> fullDb,
  ) {
    final tables = fullDb['tables'];
    final rowCountByTable = <String, int>{};
    if (tables is Map<String, dynamic>) {
      for (final entry in tables.entries) {
        final data = entry.value;
        if (data is Map<String, dynamic>) {
          rowCountByTable[entry.key] = (data['rowCount'] as num?)?.toInt() ?? 0;
        }
      }
    }

    final payload = {
      'snapshot': snapshot.fingerprint(),
      'rowCountByTable': rowCountByTable,
    };
    return jsonEncode(payload);
  }

  Future<AIContext> _buildAugmentedContext(
    AIContext base,
    Map<String, dynamic> fullDatabaseContext,
    Map<String, dynamic> richFinancialContext,
  ) async {
    final planning = await loadPlanningData();
    final structured = Map<String, dynamic>.from(base.structured)
      ..addAll({
        'listaDesejos': planning.wishList,
        'metaCurtoPrazo': planning.shortTermGoal,
        'metaLongoPrazo': planning.longTermGoal,
        'bancoDadosCompleto': fullDatabaseContext,
        'contextoFinanceiro': richFinancialContext,
      });

    final instruction =
        '${base.systemInstruction} O Saldo Atual deve ser a referência principal de qualquer análise. '
        'Nunca conclua dificuldade financeira apenas por um mês isolado com despesas maiores que receitas. '
        'Antes de responder, leia e interprete todas as tabelas disponíveis no objeto bancoDadosCompleto e o objeto contextoFinanceiro, incluindo histórico, previsões, recorrências, cartões, faturas, parcelamentos, vale-alimentação, lançamentos pendentes e recomendações. '
        'Se faltarem dados para uma conclusão, diga explicitamente que não há dados suficientes.';

    return AIContext(
      snapshot: base.snapshot,
      structured: structured,
      systemInstruction: instruction,
    );
  }

  List<AISmartTip> _buildSmartTips(
    AIContext context,
    Map<String, dynamic> fullDatabaseContext,
  ) {
    final snapshot = context.snapshot;
    final planning = context.structured;
    final transactions = _extractTransactionRows(fullDatabaseContext);
    final monthSummaries = _buildMonthSummaries(transactions);
    final now = DateTime.now();
    final tips = <AISmartTip>[];
    final tipIds = <String>{};

    void addTip({
      required String id,
      required String title,
      required String message,
      required String reason,
      int priority = 0,
      String? summary,
      String? explanation,
      String? financialImpact,
      String? recommendedAction,
    }) {
      if (message.trim().isEmpty || tipIds.contains(id)) return;
      tipIds.add(id);
      tips.add(
        AISmartTip(
          id: id,
          title: title,
          message: message,
          reason: reason,
          priority: priority,
          createdAt: now,
          summary: summary,
          explanation: explanation,
          financialImpact: financialImpact,
          recommendedAction: recommendedAction,
        ),
      );
    }

    final monthCount = monthSummaries.length;
    final hasHistory = monthCount >= 2;

    final saldoSaudavel =
        snapshot.saldoAtual > 0 && snapshot.saldoDisponivel > 0;
    if (saldoSaudavel) {
      addTip(
        id: 'saldo_saudavel',
        title: 'Saldo saudável',
        message:
            'Seu saldo atual está em ${_currency(snapshot.saldoAtual)} e o saldo disponível em ${_currency(snapshot.saldoDisponivel)}. Isso indica folga financeira no momento.',
        reason: 'saldoAtual positivo e contas futuras cobertas',
        priority: 95,
        summary:
            'Saldo disponível de ${_currency(snapshot.saldoDisponivel)} — margem positiva.',
        explanation:
            'Após considerar contas futuras, você possui folga no caixa. Utilize parte da margem para prioridades ou mantenha reserva.',
        financialImpact:
            'Margem atual ${_currency(snapshot.saldoDisponivel)} disponível para uso/ajuste.',
        recommendedAction:
            'Mantenha hábitos de controle; evite gastos supérfluos.',
      );
    } else {
      final curto = snapshot.saldoDisponivel < 0
          ? 'Após considerar contas a pagar, o saldo disponível ficou em ${_currency(snapshot.saldoDisponivel)}.'
          : 'Seu saldo atual está em ${_currency(snapshot.saldoAtual)}, com pouca margem até o próximo ciclo.';
      addTip(
        id: 'saldo_atencao',
        title: 'Atenção ao caixa',
        message:
            '$curto Ajuste gastos variáveis nos próximos dias para preservar seu saldo atual.',
        reason: 'saldo atual/disponível com baixa margem',
        priority: 100,
        summary: 'Margem curta — risco de falta de caixa.',
        explanation:
            'Seu saldo disponível está baixo e pode não cobrir despesas futuras sem ajustes.',
        financialImpact: snapshot.saldoDisponivel < 0
            ? 'Saldo disponível negativo ${_currency(snapshot.saldoDisponivel)}'
            : 'Margem atual ${_currency(snapshot.saldoDisponivel)}',
        recommendedAction:
            'Revise gastos variáveis e adie compras não essenciais; priorize contas próximas.',
      );
    }

    if (snapshot.economiaMesAnterior != 0) {
      final diff = snapshot.economiaMes - snapshot.economiaMesAnterior;
      final base = snapshot.economiaMesAnterior.abs();
      final pct = base > 0 ? (diff.abs() / base) * 100 : 0.0;
      if (diff >= 0) {
        addTip(
          id: 'economia_mes_vs_anterior_mais',
          title: 'Evolução de economia',
          message:
              'Você economizou ${_currency(diff)} a mais que no mês anterior (${pct.toStringAsFixed(1)}% de crescimento).',
          reason: 'comparação mês atual vs mês anterior',
          priority: 84,
          summary: 'Economia melhor que o mês anterior.',
          explanation:
              'Comparando os dois meses, houve um aumento na economia. Identifique o que foi reduzido para repetir.',
          financialImpact:
              'Variação positiva ${_currency(diff)} — possibilidade de poupar mais até o fim do mês.',
          recommendedAction: 'Mantenha hábitos que reduziram gastos neste mês.',
        );
      } else {
        addTip(
          id: 'economia_mes_vs_anterior_menos',
          title: 'Economia abaixo do último mês',
          message:
              'Sua economia está ${_currency(diff.abs())} abaixo do mês anterior (${pct.toStringAsFixed(1)}% de queda).',
          reason: 'comparação mês atual vs mês anterior',
          priority: 82,
          summary: 'Economia caiu frente ao mês anterior.',
          explanation:
              'Houve aumento de gastos ou redução de receitas comparado ao mês anterior.',
          financialImpact:
              'Diferença negativa ${_currency(diff.abs())} — reveja despesas que aumentaram.',
          recommendedAction:
              'Analise gastos crescentes e reduza-os onde possível.',
        );
      }
    }

    final trend3 = _economyTrend(monthSummaries, 3);
    if (trend3 != null) {
      addTip(
        id: 'economia_tendencia_3m',
        title: 'Tendência em 3 meses',
        message:
            'Nos últimos 3 meses, sua economia ${trend3 >= 0 ? 'cresceu' : 'recuou'} ${trend3.abs().toStringAsFixed(1)}% em relação ao período imediatamente anterior.',
        reason: 'comparação últimos 3 meses com período anterior',
        priority: 80,
      );
    }

    final trend6 = _economyTrend(monthSummaries, 6);
    if (trend6 != null) {
      addTip(
        id: 'economia_tendencia_6m',
        title: 'Tendência em 6 meses',
        message:
            'Na janela de 6 meses, sua economia ${trend6 >= 0 ? 'subiu' : 'caiu'} ${trend6.abs().toStringAsFixed(1)}%.',
        reason: 'comparação últimos 6 meses com janela anterior',
        priority: 76,
      );
    }

    final expenseTrend6 = _metricTrend(monthSummaries, 6, (m) => m.expenses);
    if (expenseTrend6 != null) {
      addTip(
        id: 'despesas_tendencia_6m',
        title: 'Evolução das despesas',
        message:
            'Suas despesas ${expenseTrend6 >= 0 ? 'aumentaram' : 'diminuíram'} ${expenseTrend6.abs().toStringAsFixed(1)}% na comparação dos últimos 6 meses.',
        reason: 'evolução de despesas em janelas semestrais',
        priority: 74,
      );
    }

    final incomeTrend6 = _metricTrend(monthSummaries, 6, (m) => m.incomes);
    if (incomeTrend6 != null) {
      addTip(
        id: 'receitas_tendencia_6m',
        title: 'Evolução das receitas',
        message:
            'Suas receitas ${incomeTrend6 >= 0 ? 'cresceram' : 'recuaram'} ${incomeTrend6.abs().toStringAsFixed(1)}% na comparação semestral.',
        reason: 'evolução de receitas em janelas semestrais',
        priority: 73,
      );
    }

    final balanceTrend12 = _metricTrend(monthSummaries, 12, (m) => m.economy);
    if (balanceTrend12 != null) {
      addTip(
        id: 'saldo_tendencia_12m',
        title: 'Evolução anual do saldo',
        message:
            'Na visão de 12 meses, seu saldo líquido mensal ${balanceTrend12 >= 0 ? 'melhorou' : 'piorou'} ${balanceTrend12.abs().toStringAsFixed(1)}%.',
        reason: 'comparação dos últimos 12 meses com a janela anterior',
        priority: 71,
      );
    }

    final categoryDelta = _topCategoryDelta(monthSummaries);
    if (categoryDelta != null) {
      if (categoryDelta.delta >= 0) {
        addTip(
          id: 'categoria_mais_cresceu',
          title: 'Categoria com maior alta',
          message:
              '${categoryDelta.categoryName} aumentou ${_currency(categoryDelta.delta)} (${categoryDelta.percent.toStringAsFixed(1)}%) em relação ao mês anterior.',
          reason: 'evolução por categoria mês atual vs anterior',
          priority: 79,
          summary:
              '${categoryDelta.categoryName} subiu ${categoryDelta.percent.toStringAsFixed(1)}%',
          explanation:
              'A categoria apresentou aumento significativo comparado ao mês anterior.',
          financialImpact:
              'Impacto estimado: ${_currency(categoryDelta.delta)} no mês.',
          recommendedAction:
              'Reveja gastos nessa categoria e busque reduzir em torno de ${_currency(categoryDelta.delta * 0.5)} para melhorar o balanço.',
        );
      } else {
        addTip(
          id: 'categoria_mais_reduziu',
          title: 'Categoria com maior redução',
          message:
              '${categoryDelta.categoryName} reduziu ${_currency(categoryDelta.delta.abs())} (${categoryDelta.percent.abs().toStringAsFixed(1)}%) frente ao mês anterior.',
          reason: 'evolução por categoria mês atual vs anterior',
          priority: 79,
        );
      }
    }

    final avgExpense = _historicalAverage(monthSummaries, (m) => m.expenses);
    if (avgExpense != null && avgExpense > 0) {
      final delta = snapshot.despesasMes - avgExpense;
      final pct = (delta.abs() / avgExpense) * 100;
      addTip(
        id: 'media_historica_despesas',
        title: 'Comparação com média histórica',
        message:
            'Seus gastos deste mês estão ${delta <= 0 ? 'abaixo' : 'acima'} da média histórica em ${pct.toStringAsFixed(1)}%.',
        reason: 'despesas do mês vs média histórica',
        priority: 72,
        summary: 'Gastos vs média histórica.',
        explanation:
            'Comparação com média dos meses anteriores indica comportamento atual.',
        financialImpact:
            'Variação de ${pct.toStringAsFixed(1)}% sobre a média.',
        recommendedAction:
            'Ajuste pequenas despesas diárias para alinhar à média.',
      );
    }

    final usoCartao = snapshot.percentualUsoLimiteCartao * 100;
    if (snapshot.limiteCartaoTotal > 0) {
      final msg = usoCartao >= 80
          ? 'Você utilizou ${usoCartao.toStringAsFixed(0)}% do limite do cartão. Vale priorizar pagamentos para recuperar margem.'
          : 'Você utilizou ${usoCartao.toStringAsFixed(0)}% do limite do cartão, mantendo ${_currency(snapshot.limiteCartaoDisponivel)} livres.';
      addTip(
        id: 'uso_cartao',
        title: 'Uso do cartão',
        message: msg,
        reason: 'limite total, utilizado e disponível',
        priority: usoCartao >= 80 ? 97 : 68,
        summary:
            'Percentual do limite utilizado: ${usoCartao.toStringAsFixed(0)}%',
        explanation: 'Indica quanto do limite está em uso atualmente.',
        financialImpact:
            'Limite disponível ${_currency(snapshot.limiteCartaoDisponivel)}.',
        recommendedAction: usoCartao >= 80
            ? 'Priorize pagamentos para reduzir utilização do limite.'
            : 'Mantenha controle; evite aumentar aproveitamento do limite.',
      );
    }

    if (snapshot.quantidadeContasAPagar > 0) {
      addTip(
        id: 'contas_proximas',
        title: 'Contas próximas do vencimento',
        message:
            'Você tem ${snapshot.quantidadeContasAPagar} conta(s) a pagar somando ${_currency(snapshot.contasAPagar)}. Próximo vencimento em ${_formatDate(snapshot.proximoVencimentoConta)}.',
        reason: 'contas a pagar futuras',
        priority: 90,
        summary: 'Contas a pagar somando ${_currency(snapshot.contasAPagar)}',
        explanation:
            'Existem compromissos financeiros próximos que podem impactar seu saldo.',
        financialImpact: 'Total a pagar: ${_currency(snapshot.contasAPagar)}',
        recommendedAction:
            'Priorize o pagamento das contas críticas ou agende lembretes.',
      );
    }

    if (snapshot.previsaoDiasParaSaldoNegativo != null) {
      addTip(
        id: 'risco_ate_salario',
        title: 'Risco até o próximo salário',
        message:
            'Mantendo o ritmo atual, seu saldo disponível pode ficar pressionado em ${snapshot.previsaoDiasParaSaldoNegativo} dia(s).',
        reason: 'projeção por saldo disponível e gasto diário',
        priority: 99,
        summary:
            'Projeção: saldo disponível pode ficar pressionado em ${snapshot.previsaoDiasParaSaldoNegativo} dia(s).',
        explanation:
            'Com os gastos médios diários atuais, a reserva pode não ser suficiente até a próxima entrada.',
        financialImpact:
            'Projeção de exposição financeira: ${_currency(snapshot.saldoDisponivel)} disponível.',
        recommendedAction:
            'Reduza gastos diários e priorize cobranças ou receitas previstas.',
      );
    }

    final unusual = _findUnusualExpenses(transactions);
    if (unusual != null) {
      addTip(
        id: 'despesa_incomum',
        title: 'Despesa incomum detectada',
        message:
            'A despesa "${unusual.description}" (${_currency(unusual.amount)}) ficou acima do padrão histórico recente.',
        reason: 'outlier por valor comparado à média de despesas',
        priority: 88,
        summary: 'Despesa acima do padrão para esta categoria/descrição.',
        explanation:
            'Valor detectado excede o limiar médio recente; pode ser um gasto pontual ou erro.',
        financialImpact: 'Valor atípico: ${_currency(unusual.amount)}',
        recommendedAction:
            'Revise a transação e confirme se é recorrente ou um erro.',
      );
    }

    final repetitive = _findRepetitivePurchase(transactions);
    if (repetitive != null) {
      addTip(
        id: 'compra_repetitiva',
        title: 'Compra repetitiva',
        message:
            '"${repetitive.description}" apareceu ${repetitive.count} vezes recentemente, totalizando ${_currency(repetitive.total)}.',
        reason: 'repetição de descrição de despesa no período',
        priority: 77,
        summary:
            'Padrão repetitivo detectado: ${repetitive.count} ocorrências.',
        explanation:
            'Compras com mesma descrição podem indicar assinatura, débito recorrente ou comportamento habitual.',
        financialImpact: 'Total gasto: ${_currency(repetitive.total)}',
        recommendedAction:
            'Verifique assinaturas e considere cancelar/ajustar se não forem necessárias.',
      );
    }

    final shortTermGoal = planning['metaCurtoPrazo'] as double?;
    if (shortTermGoal != null && shortTermGoal > 0) {
      final pct = (snapshot.saldoAtual / shortTermGoal) * 100;
      final clamped = pct.clamp(0, 999).toStringAsFixed(1);
      addTip(
        id: 'meta_curto_prazo',
        title: 'Progresso da meta',
        message:
            'Seu saldo atual cobre $clamped% da meta de curto prazo (${_currency(shortTermGoal)}).',
        reason: 'comparação saldo atual com meta de curto prazo',
        priority: 69,
      );
    }

    final bestMonth = _bestMonth(monthSummaries);
    if (bestMonth != null) {
      addTip(
        id: 'melhor_mes',
        title: 'Melhor mês do período',
        message:
            'Seu melhor mês foi ${_monthLabel(bestMonth.key)} com economia de ${_currency(bestMonth.economy)}.',
        reason: 'maior economia mensal no histórico',
        priority: 66,
      );
    }

    final worstMonth = _worstMonth(monthSummaries);
    if (worstMonth != null) {
      addTip(
        id: 'pior_mes',
        title: 'Mês mais desafiador',
        message:
            'Seu mês mais pressionado foi ${_monthLabel(worstMonth.key)} com resultado de ${_currency(worstMonth.economy)}.',
        reason: 'menor economia mensal no histórico',
        priority: 65,
      );
    }

    if (!hasHistory) {
      addTip(
        id: 'dados_insuficientes',
        title: 'Histórico ainda curto',
        message:
            'Ainda não há histórico suficiente para comparações amplas de 3, 6 e 12 meses. Vou melhorar as análises conforme novos lançamentos.',
        reason: 'poucos meses com movimentação',
        priority: 101,
      );
    }

    tips.sort((a, b) => b.priority.compareTo(a.priority));
    return tips.take(12).toList();
  }

  List<_TxRow> _extractTransactionRows(Map<String, dynamic> fullDb) {
    final tables = fullDb['tables'];
    if (tables is! Map<String, dynamic>) return const [];

    final txTable = tables.entries.firstWhere((entry) {
      final key = entry.key.toLowerCase();
      if (!key.contains('trans')) return false;
      final value = entry.value;
      if (value is! Map<String, dynamic>) return false;
      final rows = value['rows'];
      return rows is List && rows.isNotEmpty;
    }, orElse: () => const MapEntry<String, dynamic>('', null));

    if (txTable.key.isEmpty || txTable.value is! Map<String, dynamic>) {
      return const [];
    }

    final rows = (txTable.value as Map<String, dynamic>)['rows'];
    if (rows is! List) return const [];

    final output = <_TxRow>[];
    for (final raw in rows) {
      if (raw is! Map) continue;
      final row = raw.cast<String, dynamic>();
      final date = DateTime.tryParse((row['data'] ?? '').toString());
      final type = (row['tipo'] ?? '').toString().trim();
      final amount = _toDouble(row['valor']);
      if (date == null || type.isEmpty || amount == 0) continue;

      output.add(
        _TxRow(
          date: date,
          type: type,
          amount: amount,
          description: (row['descricao'] ?? '').toString().trim(),
          category: (row['categoriaNome'] ?? row['categoria'] ?? '').toString(),
        ),
      );
    }

    output.sort((a, b) => a.date.compareTo(b.date));
    return output;
  }

  List<_MonthSummary> _buildMonthSummaries(List<_TxRow> rows) {
    final grouped = <String, _MonthSummaryBuilder>{};
    for (final row in rows) {
      final key = _monthKey(row.date);
      grouped.putIfAbsent(key, () => _MonthSummaryBuilder(key));
      grouped[key]!.add(row);
    }

    final summaries = grouped.values.map((item) => item.build()).toList();
    summaries.sort((a, b) => a.key.compareTo(b.key));
    return summaries;
  }

  double? _economyTrend(List<_MonthSummary> data, int window) {
    return _metricTrend(data, window, (m) => m.economy);
  }

  double? _metricTrend(
    List<_MonthSummary> data,
    int window,
    double Function(_MonthSummary) pick,
  ) {
    if (data.length < window * 2) return null;
    final current = data.sublist(data.length - window);
    final previous = data.sublist(
      data.length - (window * 2),
      data.length - window,
    );

    final currentAvg =
        current.map(pick).fold<double>(0, (a, b) => a + b) / window;
    final previousAvg =
        previous.map(pick).fold<double>(0, (a, b) => a + b) / window;
    if (previousAvg == 0) return null;
    return ((currentAvg - previousAvg) / previousAvg.abs()) * 100;
  }

  _CategoryDelta? _topCategoryDelta(List<_MonthSummary> summaries) {
    if (summaries.length < 2) return null;

    final current = summaries[summaries.length - 1].expenseByCategory;
    final previous = summaries[summaries.length - 2].expenseByCategory;
    if (current.isEmpty || previous.isEmpty) return null;

    _CategoryDelta? best;
    for (final entry in current.entries) {
      final old = previous[entry.key] ?? 0;
      if (old <= 0) continue;
      final delta = entry.value - old;
      final pct = (delta / old) * 100;
      final candidate = _CategoryDelta(
        categoryName: entry.key,
        delta: delta,
        percent: pct,
      );

      if (best == null || candidate.delta.abs() > best.delta.abs()) {
        best = candidate;
      }
    }
    return best;
  }

  double? _historicalAverage(
    List<_MonthSummary> summaries,
    double Function(_MonthSummary) pick,
  ) {
    if (summaries.length < 3) return null;
    final total = summaries.map(pick).fold<double>(0, (a, b) => a + b);
    return total / summaries.length;
  }

  _TxRow? _findUnusualExpenses(List<_TxRow> rows) {
    final expenses = rows
        .where((row) => row.type.toLowerCase() == 'despesa')
        .toList();
    if (expenses.length < 8) return null;
    final avg =
        expenses.map((item) => item.amount).fold<double>(0, (a, b) => a + b) /
        expenses.length;
    final threshold = avg * 2.2;
    final outliers = expenses
        .where((item) => item.amount >= threshold)
        .toList();
    if (outliers.isEmpty) return null;
    outliers.sort((a, b) => b.amount.compareTo(a.amount));
    return outliers.first;
  }

  _RepeatedPurchase? _findRepetitivePurchase(List<_TxRow> rows) {
    final now = DateTime.now();
    final cutoff = now.subtract(const Duration(days: 75));
    final expenses = rows
        .where((row) => row.type.toLowerCase() == 'despesa')
        .where((row) => row.date.isAfter(cutoff))
        .where((row) => row.description.trim().length >= 3)
        .toList();
    if (expenses.length < 6) return null;

    final grouped = <String, List<_TxRow>>{};
    for (final item in expenses) {
      final key = item.description.toLowerCase().trim();
      grouped.putIfAbsent(key, () => <_TxRow>[]).add(item);
    }

    _RepeatedPurchase? best;
    for (final entry in grouped.entries) {
      if (entry.value.length < 4) continue;
      final total = entry.value.fold<double>(
        0,
        (acc, item) => acc + item.amount,
      );
      final candidate = _RepeatedPurchase(
        description: entry.value.first.description,
        count: entry.value.length,
        total: total,
      );
      if (best == null || candidate.count > best.count) {
        best = candidate;
      }
    }
    return best;
  }

  _MonthSummary? _bestMonth(List<_MonthSummary> summaries) {
    if (summaries.isEmpty) return null;
    return summaries.reduce((a, b) => a.economy >= b.economy ? a : b);
  }

  _MonthSummary? _worstMonth(List<_MonthSummary> summaries) {
    if (summaries.isEmpty) return null;
    return summaries.reduce((a, b) => a.economy <= b.economy ? a : b);
  }

  String _monthLabel(String key) {
    final parts = key.split('-');
    if (parts.length != 2) return key;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null || month < 1 || month > 12) return key;

    const months = [
      'jan',
      'fev',
      'mar',
      'abr',
      'mai',
      'jun',
      'jul',
      'ago',
      'set',
      'out',
      'nov',
      'dez',
    ];
    return '${months[month - 1]}/$year';
  }

  String _monthKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    return '${date.year}-$month';
  }

  String _formatDate(String raw) {
    final date = DateTime.tryParse(raw);
    if (date == null) return '--/--/----';
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) {
      return double.tryParse(value.replaceAll(',', '.')) ?? 0;
    }
    return 0;
  }

  String _currency(double value) {
    final signal = value < 0 ? '-' : '';
    final abs = value.abs();
    final integer = abs.floor();
    final decimal = ((abs - integer) * 100).round().toString().padLeft(2, '0');
    final groups = <String>[];
    var source = integer;
    if (source == 0) {
      groups.add('0');
    } else {
      while (source > 0) {
        final group = (source % 1000).toString().padLeft(
          groups.isEmpty ? 1 : 3,
          '0',
        );
        groups.insert(0, group);
        source = source ~/ 1000;
      }
    }
    return '${signal}R\$ ${groups.join('.')},$decimal';
  }
}

class _TxRow {
  const _TxRow({
    required this.date,
    required this.type,
    required this.amount,
    required this.description,
    required this.category,
  });

  final DateTime date;
  final String type;
  final double amount;
  final String description;
  final String category;
}

class _MonthSummaryBuilder {
  _MonthSummaryBuilder(this.key);

  final String key;
  double incomes = 0;
  double expenses = 0;
  final Map<String, double> expenseByCategory = <String, double>{};

  void add(_TxRow row) {
    final normalizedType = row.type.toLowerCase();
    if (normalizedType == 'receita') {
      incomes += row.amount;
      return;
    }
    if (normalizedType == 'despesa') {
      expenses += row.amount;
      final category = row.category.trim().isEmpty
          ? 'Sem categoria'
          : row.category.trim();
      expenseByCategory[category] =
          (expenseByCategory[category] ?? 0) + row.amount;
    }
  }

  _MonthSummary build() {
    return _MonthSummary(
      key: key,
      incomes: incomes,
      expenses: expenses,
      expenseByCategory: expenseByCategory,
    );
  }
}

class _MonthSummary {
  const _MonthSummary({
    required this.key,
    required this.incomes,
    required this.expenses,
    required this.expenseByCategory,
  });

  final String key;
  final double incomes;
  final double expenses;
  final Map<String, double> expenseByCategory;

  double get economy => incomes - expenses;
}

class _CategoryDelta {
  const _CategoryDelta({
    required this.categoryName,
    required this.delta,
    required this.percent,
  });

  final String categoryName;
  final double delta;
  final double percent;
}

class _RepeatedPurchase {
  const _RepeatedPurchase({
    required this.description,
    required this.count,
    required this.total,
  });

  final String description;
  final int count;
  final double total;
}
