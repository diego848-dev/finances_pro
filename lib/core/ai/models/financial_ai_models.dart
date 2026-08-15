import 'dart:convert';

enum AIMessageRole { user, assistant }

enum FinanceAIEventType {
  appStartup,
  newTransaction,
  recurringLaunch,
  creditCardPayment,
  incomeReceived,
  significantExpenseChange,
  projectedBalanceChanged,
  goalReached,
  manualRefresh,
}

class AIChatMessage {
  const AIChatMessage({
    required this.role,
    required this.text,
    required this.createdAt,
  });

  final AIMessageRole role;
  final String text;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return {
      'role': role.name,
      'text': text,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory AIChatMessage.fromMap(Map<String, dynamic> map) {
    final roleName = (map['role'] as String? ?? 'assistant').trim();
    return AIChatMessage(
      role: roleName == AIMessageRole.user.name
          ? AIMessageRole.user
          : AIMessageRole.assistant,
      text: map['text'] as String? ?? '',
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  static String encodeList(List<AIChatMessage> messages) {
    return jsonEncode(messages.map((message) => message.toMap()).toList());
  }

  static List<AIChatMessage> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map((item) => AIChatMessage.fromMap(item.cast<String, dynamic>()))
        .toList();
  }
}

class AIInsight {
  const AIInsight({
    required this.title,
    required this.message,
    required this.priority,
    required this.createdAt,
    required this.reason,
    this.greeting,
    this.emoji,
    this.sections,
    this.alerts,
    this.allData,
  });

  final String title;
  final String message;
  final int priority;
  final DateTime createdAt;
  final String reason;
  final String? greeting;
  final String? emoji;
  final List<Map<String, dynamic>>? sections;
  final List<Map<String, dynamic>>? alerts;
  final Map<String, dynamic>? allData;

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'message': message,
      'priority': priority,
      'createdAt': createdAt.toIso8601String(),
      'reason': reason,
      'greeting': greeting,
      'emoji': emoji,
      'sections': sections,
      'alerts': alerts,
      'allData': allData,
    };
  }

  factory AIInsight.fromMap(Map<String, dynamic> map) {
    return AIInsight(
      title: map['title'] as String? ?? 'Assistente Financeiro',
      message: map['message'] as String? ?? '',
      priority: (map['priority'] as num?)?.toInt() ?? 0,
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
      reason: map['reason'] as String? ?? 'unknown',
      greeting: map['greeting'] as String?,
      emoji: map['emoji'] as String?,
      sections: (map['sections'] as List?)?.cast<Map<String, dynamic>>(),
      alerts: (map['alerts'] as List?)?.cast<Map<String, dynamic>>(),
      allData: map['allData'] as Map<String, dynamic>?,
    );
  }
}

class CategoryExpense {
  const CategoryExpense({
    required this.categoryId,
    required this.categoryName,
    required this.amount,
  });

  final int categoryId;
  final String categoryName;
  final double amount;
}

class FinancialSnapshot {
  const FinancialSnapshot({
    required this.generatedAt,
    required this.saldoAtual,
    required this.saldoPrevisto,
    required this.saldoDisponivel,
    required this.receitasMes,
    required this.receitasMesAnterior,
    required this.despesasMes,
    required this.despesasMesAnterior,
    required this.economiaMes,
    required this.economiaMesAnterior,
    required this.mediaDespesas3Meses,
    required this.contasAPagar,
    required this.quantidadeContasAPagar,
    required this.proximoVencimentoConta,
    required this.totalCartoes,
    required this.limiteCartaoTotal,
    required this.limiteCartaoUtilizado,
    required this.limiteCartaoDisponivel,
    required this.percentualUsoLimiteCartao,
    required this.totalFaturasEmAberto,
    required this.proximoVencimentoFatura,
    required this.saldoValeAlimentacao,
    required this.dataProximaRecargaVale,
    required this.receitasHoje,
    required this.salarioEntrouHoje,
    required this.contasVencendoAmanha,
    required this.totalContasVencendoAmanha,
    required this.gastoMedioDiarioMes,
    required this.diasRestantesMes,
    required this.podeGastarPorDia,
    required this.previsaoDiasParaSaldoNegativo,
    required this.projectedTomorrow,
    required this.projected7Days,
    required this.projected15Days,
    required this.projectedEndOfMonth,
    required this.nextSalaryAmount,
    required this.nextSalaryDate,
    required this.maiorCategoriaDespesaMes,
    required this.despesasPorCategoriaMes,
    required this.variacaoCategoriasMes,
    required this.economiaPorMesAno,
    required this.metaEconomiaMensal,
  });

  final DateTime generatedAt;
  final double saldoAtual;
  final double saldoPrevisto;
  final double saldoDisponivel;
  final double receitasMes;
  final double receitasMesAnterior;
  final double despesasMes;
  final double despesasMesAnterior;
  final double economiaMes;
  final double economiaMesAnterior;
  final double mediaDespesas3Meses;
  final double contasAPagar;
  final int quantidadeContasAPagar;
  final String proximoVencimentoConta;
  final int totalCartoes;
  final double limiteCartaoTotal;
  final double limiteCartaoUtilizado;
  final double limiteCartaoDisponivel;
  final double percentualUsoLimiteCartao;
  final double totalFaturasEmAberto;
  final String proximoVencimentoFatura;
  final double saldoValeAlimentacao;
  final String dataProximaRecargaVale;
  final double receitasHoje;
  final bool salarioEntrouHoje;
  final List<String> contasVencendoAmanha;
  final double totalContasVencendoAmanha;
  final double gastoMedioDiarioMes;
  final int diasRestantesMes;
  final double podeGastarPorDia;
  final int? previsaoDiasParaSaldoNegativo;
  final double projectedTomorrow;
  final double projected7Days;
  final double projected15Days;
  final double projectedEndOfMonth;
  final double? nextSalaryAmount;
  final String? nextSalaryDate;
  final CategoryExpense? maiorCategoriaDespesaMes;
  final List<CategoryExpense> despesasPorCategoriaMes;
  final Map<String, double> variacaoCategoriasMes;
  final Map<String, double> economiaPorMesAno;
  final double? metaEconomiaMensal;

  String fingerprint() {
    final core = {
      'saldoAtual': saldoAtual.toStringAsFixed(2),
      'saldoPrevisto': saldoPrevisto.toStringAsFixed(2),
      'receitasMes': receitasMes.toStringAsFixed(2),
      'despesasMes': despesasMes.toStringAsFixed(2),
      'economiaMes': economiaMes.toStringAsFixed(2),
      'contasAPagar': contasAPagar.toStringAsFixed(2),
      'totalFaturasEmAberto': totalFaturasEmAberto.toStringAsFixed(2),
      'percentualUsoLimiteCartao': percentualUsoLimiteCartao.toStringAsFixed(4),
      'salarioEntrouHoje': salarioEntrouHoje,
      'contasAmanha': totalContasVencendoAmanha.toStringAsFixed(2),
      'topCategoria': maiorCategoriaDespesaMes?.categoryName ?? '',
      'topCategoriaValor': (maiorCategoriaDespesaMes?.amount ?? 0)
          .toStringAsFixed(2),
    };
    return jsonEncode(core);
  }
}

class AIContext {
  const AIContext({
    required this.snapshot,
    required this.structured,
    required this.systemInstruction,
  });

  final FinancialSnapshot snapshot;
  final Map<String, dynamic> structured;
  final String systemInstruction;
}

class AIReply {
  const AIReply({required this.text});

  final String text;
}

class AISmartTip {
  const AISmartTip({
    required this.id,
    required this.title,
    required this.message,
    required this.reason,
    required this.createdAt,
    this.priority = 0,
    this.summary,
    this.explanation,
    this.financialImpact,
    this.recommendedAction,
  });

  final String id;
  final String title;
  final String message;
  final String reason;
  final DateTime createdAt;
  final int priority;
  final String? summary;
  final String? explanation;
  final String? financialImpact;
  final String? recommendedAction;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'reason': reason,
      'createdAt': createdAt.toIso8601String(),
      'priority': priority,
      'summary': summary,
      'explanation': explanation,
      'financialImpact': financialImpact,
      'recommendedAction': recommendedAction,
    };
  }

  factory AISmartTip.fromMap(Map<String, dynamic> map) {
    return AISmartTip(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? 'Dica Inteligente',
      message: map['message'] as String? ?? '',
      reason: map['reason'] as String? ?? 'sem contexto',
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
      priority: (map['priority'] as num?)?.toInt() ?? 0,
      summary: map['summary'] as String?,
      explanation: map['explanation'] as String?,
      financialImpact: map['financialImpact'] as String?,
      recommendedAction: map['recommendedAction'] as String?,
    );
  }
}

class AISmartTipsState {
  const AISmartTipsState({
    required this.tips,
    required this.generatedAt,
    required this.fingerprint,
  });

  final List<AISmartTip> tips;
  final DateTime generatedAt;
  final String fingerprint;

  Map<String, dynamic> toMap() {
    return {
      'tips': tips.map((tip) => tip.toMap()).toList(),
      'generatedAt': generatedAt.toIso8601String(),
      'fingerprint': fingerprint,
    };
  }

  factory AISmartTipsState.fromMap(Map<String, dynamic> map) {
    final tipsRaw = map['tips'] as List? ?? const [];
    return AISmartTipsState(
      tips: tipsRaw
          .whereType<Map>()
          .map((item) => AISmartTip.fromMap(item.cast<String, dynamic>()))
          .toList(),
      generatedAt:
          DateTime.tryParse(map['generatedAt'] as String? ?? '') ??
          DateTime.now(),
      fingerprint: map['fingerprint'] as String? ?? '',
    );
  }
}
