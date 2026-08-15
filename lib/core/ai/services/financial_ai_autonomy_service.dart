import 'dart:convert';

import '../models/financial_ai_models.dart';
import '../providers/ai_provider.dart';
import '../providers/hybrid_financial_ai_provider.dart';
import 'ai_context_builder.dart';
import 'financial_intelligence_service.dart';

class FinancialAIAnalysisState {
  FinancialAIAnalysisState({
    required this.snapshot,
    required this.insight,
    required this.generatedAt,
    required this.events,
    required this.changed,
    required this.fingerprint,
    required this.isOnline,
  });

  final FinancialSnapshot snapshot;
  final AIInsight insight;
  final DateTime generatedAt;
  final List<String> events;
  final bool changed;
  final String fingerprint;
  final bool isOnline;
}

class FinancialAIAutonomyService {
  FinancialAIAutonomyService({
    FinancialIntelligenceService? intelligenceService,
    AIContextBuilder? contextBuilder,
    AIProvider? provider,
  }) : _intelligenceService =
           intelligenceService ?? FinancialIntelligenceService(),
       _contextBuilder = contextBuilder ?? AIContextBuilder(),
       _provider = provider ?? HybridFinancialAIProvider();

  final FinancialIntelligenceService _intelligenceService;
  final AIContextBuilder _contextBuilder;
  final AIProvider _provider;

  String? _lastFingerprint;
  AIInsight? _lastInsight;
  FinancialSnapshot? _previousSnapshot;

  bool get isOnline {
    if (_provider is HybridFinancialAIProvider) {
      return _provider.isOnline;
    }
    return true;
  }

  Future<void> initialize() async {
    if (_provider is HybridFinancialAIProvider) {
      await _provider.initialize();
    }
  }

  Future<FinancialAIAnalysisState> analyze({bool force = false}) async {
    final snapshot = await _intelligenceService.buildSnapshot();
    final richContext = await _intelligenceService.buildRichFinancialContext();
    final fullDatabaseContext =
        richContext['bancoDadosCompleto'] as Map<String, dynamic>;
    final baseContext = _contextBuilder.build(snapshot);
    final context = _buildAugmentedContext(
      baseContext,
      fullDatabaseContext,
      richContext,
    );

    final fingerprint = _buildFingerprint(snapshot, fullDatabaseContext);
    final changed = force || fingerprint != _lastFingerprint;
    final events = _detectEvents(_previousSnapshot, snapshot);

    AIInsight insight;
    if (changed || _lastInsight == null) {
      try {
        insight = await _generateInsight(context, snapshot, events);
      } catch (_) {
        insight = _buildFallbackInsight(snapshot, events);
      }
      _lastInsight = insight;
      _lastFingerprint = fingerprint;
    } else {
      insight = _lastInsight!;
    }

    _previousSnapshot = snapshot;

    return FinancialAIAnalysisState(
      snapshot: snapshot,
      insight: insight,
      generatedAt: DateTime.now(),
      events: events,
      changed: changed,
      fingerprint: fingerprint,
      isOnline: isOnline,
    );
  }

  Future<AIInsight> _generateInsight(
    AIContext context,
    FinancialSnapshot snapshot,
    List<String> events,
  ) async {
    final prompt = _buildDynamicPrompt(snapshot, events);
    final reply = await _provider.reply(
      userMessage: prompt,
      context: context,
      history: const [],
    );

    return AIInsight(
      title: snapshot.saldoDisponivel < 0
          ? 'Alerta financeiro urgente'
          : 'Consultor financeiro ativo',
      message: _normalizeInsightMessage(reply.text),
      priority: snapshot.saldoDisponivel < 0 ? 100 : 80,
      createdAt: DateTime.now(),
      reason: 'autonomous_dynamic_insight',
      greeting: _greetingByHour(),
      emoji: _emojiForSnapshot(snapshot),
      allData: {'events': events, 'source': isOnline ? 'online' : 'offline'},
    );
  }

  AIInsight _buildFallbackInsight(
    FinancialSnapshot snapshot,
    List<String> events,
  ) {
    final message = _buildFallbackMessage(snapshot, events);

    return AIInsight(
      title: 'IA local ativa',
      message: _normalizeInsightMessage(message),
      priority: snapshot.saldoDisponivel < 0 ? 98 : 70,
      createdAt: DateTime.now(),
      reason: 'local_fallback_insight',
      greeting: _greetingByHour(),
      emoji: _emojiForSnapshot(snapshot),
      allData: {'events': events, 'source': isOnline ? 'online' : 'offline'},
    );
  }

  String _buildFallbackMessage(
    FinancialSnapshot snapshot,
    List<String> events,
  ) {
    if (snapshot.saldoDisponivel < 0) {
      return 'Seu saldo disponível está negativo em ${_currency(snapshot.saldoDisponivel)}; reduza despesas e revise contas futuras para proteger o caixa.';
    }

    if (snapshot.previsaoDiasParaSaldoNegativo != null) {
      return 'Seu saldo previsto ficará negativo em ${snapshot.previsaoDiasParaSaldoNegativo} dias se mantiver os gastos atuais.';
    }

    if (snapshot.percentualUsoLimiteCartao >= 0.8) {
      return 'Seu cartão utiliza ${(snapshot.percentualUsoLimiteCartao * 100).toStringAsFixed(0)}% do limite; evite novas compras até reduzir o saldo devedor.';
    }

    if (snapshot.totalContasVencendoAmanha > 0) {
      return 'Há ${snapshot.totalContasVencendoAmanha.toInt()} conta(s) vencendo em breve; priorize pagamentos críticos e preserve o saldo disponível.';
    }

    if (snapshot.despesasMes > snapshot.receitasMes) {
      final diff = snapshot.despesasMes - snapshot.receitasMes;
      return 'Despesas do mês superam receitas em ${_currency(diff)}; corte categorias recorrentes para equilibrar o orçamento.';
    }

    if (snapshot.economiaMes > snapshot.economiaMesAnterior) {
      return 'Sua economia melhorou em relação ao mês anterior e há espaço para ajustar despesas variáveis.';
    }

    return 'Reveja as contas futuras e mantenha o foco no saldo disponível para evitar comprometer o caixa.';
  }

  String _normalizeInsightMessage(String message) {
    final cleaned = message
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    const maxLength = 160;
    if (cleaned.length <= maxLength) return cleaned;
    return '${cleaned.substring(0, maxLength - 1).trimRight()}…';
  }

  String _buildDynamicPrompt(FinancialSnapshot snapshot, List<String> events) {
    final buffer = StringBuffer();
    buffer.writeln(
      'Você é um consultor financeiro pessoal autônomo que monitora e interpreta dados do usuário.',
    );
    buffer.writeln(
      'Use apenas as informações reais e o contexto completo disponível. Responda em português do Brasil.',
    );
    buffer.writeln(
      'Analise receitas, despesas, categorias, recorrências, cartões, contas a pagar e histórico de transações para encontrar padrões, comparar períodos e prever riscos futuros.',
    );
    buffer.writeln(
      'Evite repetir apenas números ou totais que já existem no dashboard; entregue recomendações práticas, personalizadas e com impacto direto na rotina do usuário.',
    );
    buffer.writeln('Dados atuais:');
    buffer.writeln('- Saldo atual: ${_currency(snapshot.saldoAtual)}');
    buffer.writeln(
      '- Saldo disponível: ${_currency(snapshot.saldoDisponivel)}',
    );
    buffer.writeln('- Receitas do mês: ${_currency(snapshot.receitasMes)}');
    buffer.writeln('- Despesas do mês: ${_currency(snapshot.despesasMes)}');
    buffer.writeln('- Economia do mês: ${_currency(snapshot.economiaMes)}');
    buffer.writeln(
      '- Contas a pagar: ${_currency(snapshot.contasAPagar)} (${snapshot.quantidadeContasAPagar} contas)',
    );
    buffer.writeln(
      '- Uso do cartão: ${(snapshot.percentualUsoLimiteCartao * 100).toStringAsFixed(0)}%',
    );
    buffer.writeln(
      '- Gasto diário recomendado: ${_currency(snapshot.podeGastarPorDia)}',
    );
    buffer.writeln(
      '- Previsão de saldo negativo: ${snapshot.previsaoDiasParaSaldoNegativo ?? 'sem risco imediato'}',
    );
    if (events.isNotEmpty) {
      buffer.writeln('Eventos detectados:');
      for (final event in events) {
        buffer.writeln('- $event');
      }
    }
    buffer.writeln(
      'Gere apenas UMA frase de insight financeiro acionável e direto. Mantenha o texto curto e adequado para um card, com no máximo 140 caracteres.',
    );
    buffer.writeln(
      'Varie a análise entre perspectivas de salário, saldo, previsão de caixa, contas a pagar, cartão de crédito, categorias e economia potencial.',
    );
    buffer.writeln(
      'Priorize riscos de caixa, contas vencidas, uso de cartão ou oportunidades de economia. Se não houver risco imediato, destaque a principal oportunidade de economia.',
    );
    buffer.writeln(
      'Não use listas, emojis ou texto motivacional. Não invente dados. Use apenas fatos derivados do contexto financeiro.',
    );
    return buffer.toString();
  }

  String _buildFingerprint(
    FinancialSnapshot snapshot,
    Map<String, dynamic> fullDatabaseContext,
  ) {
    final payload = {
      'snapshot': snapshot.fingerprint(),
      'tables': fullDatabaseContext['tables'],
      'generatedAt': snapshot.generatedAt.toIso8601String(),
    };
    return jsonEncode(payload);
  }

  AIContext _buildAugmentedContext(
    AIContext base,
    Map<String, dynamic> fullDatabaseContext,
    Map<String, dynamic> richFinancialContext,
  ) {
    final structured = Map<String, dynamic>.from(base.structured)
      ..addAll({
        'bancoDadosCompleto': fullDatabaseContext,
        'contextoFinanceiro': richFinancialContext,
      });

    final instruction =
        '${base.systemInstruction} Analise os dados em tempo real e priorize o status de caixa, previsão de gastos e eventos recentes.';

    return AIContext(
      snapshot: base.snapshot,
      structured: structured,
      systemInstruction: instruction,
    );
  }

  List<String> _detectEvents(
    FinancialSnapshot? previous,
    FinancialSnapshot current,
  ) {
    final events = <String>[];
    if (previous == null) {
      return events;
    }

    if (current.saldoDisponivel != previous.saldoDisponivel) {
      final diff = current.saldoDisponivel - previous.saldoDisponivel;
      events.add(
        diff > 0
            ? 'Saldo disponível aumentou ${_currency(diff)}.'
            : 'Saldo disponível caiu ${_currency(diff.abs())}.',
      );
    }

    if (current.receitasMes != previous.receitasMes) {
      final diff = current.receitasMes - previous.receitasMes;
      if (diff > 0) {
        events.add('Receitas do mês cresceram ${_currency(diff)}.');
      }
    }

    if (current.despesasMes != previous.despesasMes) {
      final diff = current.despesasMes - previous.despesasMes;
      events.add(
        diff > 0
            ? 'Despesas do mês subiram ${_currency(diff)}.'
            : 'Despesas do mês reduziram ${_currency(diff.abs())}.',
      );
    }

    if (current.quantidadeContasAPagar != previous.quantidadeContasAPagar) {
      events.add(
        'Número de contas a pagar mudou para ${current.quantidadeContasAPagar}.',
      );
    }

    if (current.previsaoDiasParaSaldoNegativo !=
        previous.previsaoDiasParaSaldoNegativo) {
      final text = current.previsaoDiasParaSaldoNegativo == null
          ? 'Risco de saldo negativo foi reduzido.'
          : 'Previsão de saldo negativo em ${current.previsaoDiasParaSaldoNegativo} dia(s).';
      events.add(text);
    }

    if (current.percentualUsoLimiteCartao >= 0.8 &&
        previous.percentualUsoLimiteCartao < 0.8) {
      events.add('Uso do cartão ultrapassou 80%.');
    }

    if (current.contasVencendoAmanha.isNotEmpty &&
        current.contasVencendoAmanha.length !=
            previous.contasVencendoAmanha.length) {
      events.add(
        'Existem ${current.contasVencendoAmanha.length} conta(s) vencendo amanhã.',
      );
    }

    if (events.isEmpty) {
      events.add('Nenhuma mudança crítica detectada desde a última análise.');
    }
    return events;
  }

  String _currency(double value) {
    final prefix = value < 0 ? '-' : '';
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
    return '${prefix}R\$ ${groups.join('.')},$decimal';
  }

  String _greetingByHour() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Bom dia';
    if (hour < 18) return 'Boa tarde';
    return 'Boa noite';
  }

  String _emojiForSnapshot(FinancialSnapshot snapshot) {
    if (snapshot.saldoDisponivel < 0) return '⚠️';
    if (snapshot.despesasMes > snapshot.receitasMes) return '😕';
    if (snapshot.percentualUsoLimiteCartao > 0.8) return '💳';
    if (snapshot.economiaMes > snapshot.economiaMesAnterior) return '😊';
    return '🔍';
  }
}
