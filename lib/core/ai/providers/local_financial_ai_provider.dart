import '../models/financial_ai_models.dart';
import 'ai_provider.dart';

class LocalFinancialAIProvider implements AIProvider {
  @override
  Future<AIReply> reply({
    required String userMessage,
    required AIContext context,
    required List<AIChatMessage> history,
  }) async {
    final text = _normalize(userMessage);
    final snapshot = context.snapshot;
    final fullDb = context.structured['bancoDadosCompleto'];
    final tableCount = _readTableCount(fullDb);
    final sourceHint = tableCount > 0
        ? ' Analisei $tableCount tabela(s) do seu banco para responder com mais contexto.'
        : '';

    if (_matchesAny(text, [
      'quanto gastei',
      'gastei este mes',
      'gastei esse mes',
      'despesas do mes',
    ])) {
      return AIReply(
        text:
            'Seu saldo atual está em ${_currency(snapshot.saldoAtual)}. No mês corrente, suas despesas somam ${_currency(snapshot.despesasMes)}.$sourceHint',
      );
    }

    if (_matchesAny(text, [
      'quanto recebi',
      'recebi este mes',
      'receitas do mes',
      'quanto entrou',
    ])) {
      return AIReply(
        text:
            'Seu saldo atual é ${_currency(snapshot.saldoAtual)}. Neste mês, entrou ${_currency(snapshot.receitasMes)} em receitas.$sourceHint',
      );
    }

    if (_matchesAny(text, [
      'quanto economizei',
      'economizei',
      'economia do mes',
    ])) {
      return AIReply(
        text:
            'Sua economia no mês está em ${_currency(snapshot.economiaMes)}, com saldo atual de ${_currency(snapshot.saldoAtual)}.$sourceHint',
      );
    }

    if (_matchesAny(text, ['maior despesa', 'maior gasto'])) {
      final maior = snapshot.maiorCategoriaDespesaMes;
      if (maior == null || maior.amount <= 0) {
        return const AIReply(
          text:
              'Ainda não tenho dados suficientes para identificar sua maior despesa no mês.',
        );
      }
      return AIReply(
        text:
            'A maior despesa recente está em ${maior.categoryName}: ${_currency(maior.amount)}. Seu saldo atual permanece em ${_currency(snapshot.saldoAtual)}.$sourceHint',
      );
    }

    if (_matchesAny(text, [
      'quanto posso gastar por dia',
      'posso gastar por dia',
      'gastar por dia',
    ])) {
      if (snapshot.diasRestantesMes <= 0) {
        return const AIReply(
          text:
              'Não consigo calcular hoje porque não há dias restantes no período atual.',
        );
      }
      return AIReply(
        text:
            'Com saldo disponível de ${_currency(snapshot.saldoDisponivel)}, você pode gastar em média ${_currency(snapshot.podeGastarPorDia)} por dia sem pressionar seu caixa atual.$sourceHint',
      );
    }

    if (_matchesAny(text, [
      'quanto falta para atingir minha meta',
      'falta para meta',
      'atingir minha meta',
    ])) {
      if (snapshot.metaEconomiaMensal == null) {
        return const AIReply(
          text:
              'Ainda não encontrei uma meta de economia cadastrada para calcular quanto falta.',
        );
      }
      final restante = snapshot.metaEconomiaMensal! - snapshot.economiaMes;
      if (restante <= 0) {
        return const AIReply(
          text: 'Você já atingiu sua meta de economia deste mês.',
        );
      }
      return AIReply(
        text:
            'Faltam ${_currency(restante)} para atingir sua meta de economia.',
      );
    }

    if (_matchesAny(text, [
      'acima da media',
      'acima da média',
      'gastando acima',
    ])) {
      if (snapshot.mediaDespesas3Meses <= 0) {
        return const AIReply(
          text:
              'Ainda não há histórico suficiente para comparar seu gasto com a média.',
        );
      }
      final variacao =
          ((snapshot.despesasMes - snapshot.mediaDespesas3Meses) /
              snapshot.mediaDespesas3Meses) *
          100;
      if (variacao > 0) {
        return AIReply(
          text:
              'Seu saldo atual está em ${_currency(snapshot.saldoAtual)} e, no recorte mensal, as despesas ficaram ${variacao.toStringAsFixed(1)}% acima da média recente.$sourceHint',
        );
      }
      return AIReply(
        text:
            'Seu saldo atual está em ${_currency(snapshot.saldoAtual)} e, no recorte mensal, as despesas ficaram ${variacao.abs().toStringAsFixed(1)}% abaixo da média recente.$sourceHint',
      );
    }

    if (_matchesAny(text, [
      'como melhorar minhas financas',
      'como melhorar minhas finanças',
      'melhorar minhas financas',
    ])) {
      final dicas = <String>[];
      if (snapshot.percentualUsoLimiteCartao >= 0.85) {
        dicas.add('reduzir uso do limite do cartão nas próximas compras');
      }
      if (snapshot.despesasMes > snapshot.receitasMes) {
        dicas.add('priorizar corte de despesas variáveis até voltar ao azul');
      }
      if (snapshot.contasAPagar > 0) {
        dicas.add('reservar caixa para contas futuras já previstas');
      }
      if (dicas.isEmpty) {
        dicas.add(
          'manter o padrão atual e reforçar uma reserva mensal automática',
        );
      }

      return AIReply(
        text:
            "Plano objetivo com base no saldo atual ${_currency(snapshot.saldoAtual)}: ${dicas.join('; ')}. Se quiser, eu detalho por categoria onde cortar primeiro.$sourceHint",
      );
    }

    if (_matchesAny(text, [
      'como economizar para minhas metas',
      'economizar para minhas metas',
      'meta curto prazo',
      'meta longo prazo',
    ])) {
      final reservaBase = snapshot.podeGastarPorDia > 0
          ? (snapshot.podeGastarPorDia * 0.15)
          : 0.0;
      return AIReply(
        text:
            'Sugestão prática: separe primeiro 15% do valor diário disponível (${_currency(reservaBase)} por dia) para metas de curto prazo e, ao fechar o mês, direcione um extra para metas de longo prazo. Posso montar um plano mensal por categoria para acelerar isso.',
      );
    }

    if (_matchesAny(text, [
      'posso comprar',
      'devo comprar',
      'comprar isso',
      'comprar esse',
      'consigo comprar',
      'posso comprar esse',
      'posso comprar isso',
    ])) {
      final amount = _extractAmount(text);
      final baseMessage = StringBuffer();
      baseMessage.writeln(
        'Saldo disponível: ${_currency(snapshot.saldoDisponivel)}. Saldo previsto: ${_currency(snapshot.saldoPrevisto)}.',
      );
      if (amount == null) {
        baseMessage.writeln(
          'Posso ajudar mais se você informar o valor da compra.',
        );
      } else {
        final afterPurchase = snapshot.saldoDisponivel - amount;
        final usoLimite = snapshot.percentualUsoLimiteCartao * 100;
        final cartaoSuggestion = snapshot.saldoValeAlimentacao >= amount
            ? 'vale-alimentação'
            : snapshot.saldoDisponivel >= amount && usoLimite < 80
            ? 'pix ou débito'
            : snapshot.limiteCartaoDisponivel >= amount
            ? 'cartão de crédito, se precisar parcelar com responsabilidade'
            : 'esperar até ter mais saldo';

        final impact = afterPurchase < 0
            ? 'Essa compra deixaria seu saldo disponível em ${_currency(afterPurchase)}.'
            : 'Após a compra, seu saldo disponível seria ${_currency(afterPurchase)}.';

        baseMessage.writeln('Valor detectado: ${_currency(amount)}. $impact');
        baseMessage.writeln(
          'Uso atual do cartão: ${usoLimite.toStringAsFixed(0)}%. Limite disponível: ${_currency(snapshot.limiteCartaoDisponivel)}.',
        );
        baseMessage.writeln(
          'Recomendação: prefira $cartaoSuggestion para não pressionar demais seu caixa.',
        );
        if (snapshot.totalFaturasEmAberto > 0) {
          baseMessage.writeln(
            'Lembre-se: há ${_currency(snapshot.totalFaturasEmAberto)} em faturas abertas, então cuidado com novas despesas no cartão.',
          );
        }
      }
      return AIReply(text: baseMessage.toString().trim());
    }

    return const AIReply(
      text:
          'Consigo ajudar com análise financeira usando saldo atual, histórico, receitas, despesas, contas, cartões e tendências. Se quiser, me pergunte por um desses pontos.',
    );
  }

  int _readTableCount(dynamic fullDb) {
    if (fullDb is! Map<String, dynamic>) return 0;
    return (fullDb['tableCount'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<AIInsight?> generateInsight({required AIContext context}) async {
    final snapshot = context.snapshot;
    final now = DateTime.now();

    final greeting = _buildGreeting(now);
    final emoji = _buildAnimatedEmoji(snapshot);
    final sections = _buildSections(snapshot);
    final alerts = _buildAlerts(snapshot);
    final allData = _buildAllData(snapshot, sections, alerts);

    final insightText = _buildLocalInsight(snapshot);

    return AIInsight(
      title: 'Painel financeiro dinâmico',
      message: _normalizeInsightMessage(insightText),
      greeting: greeting,
      emoji: emoji,
      sections: sections,
      alerts: alerts,
      allData: allData,
      priority: _dynamicPriority(snapshot),
      createdAt: now,
      reason: 'panoramic_auto_insight',
    );
  }

  String _buildLocalInsight(FinancialSnapshot snapshot) {
    if (snapshot.saldoDisponivel < 0) {
      return 'Seu saldo disponível está negativo em ${_currency(snapshot.saldoDisponivel)}; corte despesas e reveja contas futuras.';
    }

    if (snapshot.previsaoDiasParaSaldoNegativo != null) {
      return 'Seu saldo previsto ficará negativo em ${snapshot.previsaoDiasParaSaldoNegativo} dias se o ritmo atual continuar.';
    }

    if (snapshot.percentualUsoLimiteCartao >= 0.8) {
      return 'Seu cartão utiliza ${(snapshot.percentualUsoLimiteCartao * 100).toStringAsFixed(0)}% do limite; evite novas despesas até reduzir o saldo devedor.';
    }

    if (snapshot.totalContasVencendoAmanha > 0) {
      return 'Existem ${snapshot.totalContasVencendoAmanha.toInt()} conta(s) vencendo em breve; priorize os pagamentos mais urgentes.';
    }

    if (snapshot.despesasMes > snapshot.receitasMes) {
      final diff = snapshot.despesasMes - snapshot.receitasMes;
      return 'Despesas do mês superam receitas em ${_currency(diff)}; reduza as categorias mais altas para equilibrar o caixa.';
    }

    if (snapshot.economiaMes > snapshot.economiaMesAnterior) {
      return 'Sua economia melhorou em relação ao mês anterior; continue ajustando despesas variáveis para fortalecer o saldo.';
    }

    if (snapshot.podeGastarPorDia > 0) {
      return 'Sua margem diária segura é ${_currency(snapshot.podeGastarPorDia)} com o ritmo atual de despesas.';
    }

    return 'Reveja contas futuras e preserve o saldo disponível para proteger o caixa nos próximos dias.';
  }

  int _dynamicPriority(FinancialSnapshot snapshot) {
    if (snapshot.previsaoDiasParaSaldoNegativo != null &&
        snapshot.previsaoDiasParaSaldoNegativo! <= 7) {
      return 100;
    }
    if (snapshot.percentualUsoLimiteCartao >= 0.85 ||
        snapshot.totalContasVencendoAmanha > 0) {
      return 92;
    }
    if (snapshot.despesasMes > snapshot.receitasMes) {
      return 85;
    }
    return 55;
  }

  String _buildGreeting(DateTime now) {
    final hour = now.hour;
    if (hour < 12) return 'Bom dia';
    if (hour < 18) return 'Boa tarde';
    return 'Boa noite';
  }

  String _normalizeInsightMessage(String message) {
    final cleaned = message
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    const maxLength = 160;
    if (cleaned.length <= maxLength) {
      return cleaned;
    }
    return '${cleaned.substring(0, maxLength - 1).trimRight()}…';
  }

  String _buildAnimatedEmoji(FinancialSnapshot snapshot) {
    if (snapshot.saldoDisponivel < 0) {
      return '😟';
    }
    if (snapshot.despesasMes > snapshot.receitasMes) {
      return '😕';
    }
    if (snapshot.percentualUsoLimiteCartao >= 0.8) {
      return '⚠️';
    }
    if (snapshot.economiaMes > snapshot.economiaMesAnterior) {
      return '😊';
    }
    return '👀';
  }

  List<Map<String, dynamic>> _buildSections(FinancialSnapshot snapshot) {
    return [
      {
        'titulo': 'Saldo & Economia',
        'items': [
          {
            'label': 'Saldo disponível',
            'valor': _currency(snapshot.saldoDisponivel),
            'tipo': 'principal',
          },
          {
            'label': 'Economia este mês',
            'valor': _currency(snapshot.economiaMes),
            'tipo': 'positivo',
          },
          {
            'label': 'Economia mês anterior',
            'valor': _currency(snapshot.economiaMesAnterior),
            'tipo': 'neutro',
          },
        ],
      },
      {
        'titulo': 'Receitas & Despesas',
        'items': [
          {
            'label': 'Receitas este mês',
            'valor': _currency(snapshot.receitasMes),
            'tipo': 'positivo',
          },
          {
            'label': 'Receitas mês anterior',
            'valor': _currency(snapshot.receitasMesAnterior),
            'tipo': 'neutro',
          },
          {
            'label': 'Despesas este mês',
            'valor': _currency(snapshot.despesasMes),
            'tipo': 'negativo',
          },
          {
            'label': 'Despesas mês anterior',
            'valor': _currency(snapshot.despesasMesAnterior),
            'tipo': 'neutro',
          },
        ],
      },
      {
        'titulo': 'Cartão de Crédito',
        'items': [
          {
            'label': 'Limite disponível',
            'valor': _currency(snapshot.limiteCartaoDisponivel),
            'tipo': snapshot.percentualUsoLimiteCartao > 0.8
                ? 'alerta'
                : 'positivo',
          },
          {
            'label': 'Uso do limite',
            'valor':
                '${(snapshot.percentualUsoLimiteCartao * 100).toStringAsFixed(0)}%',
            'tipo': snapshot.percentualUsoLimiteCartao > 0.8
                ? 'alerta'
                : 'neutro',
          },
          {
            'label': 'Faturas em aberto',
            'valor': _currency(snapshot.totalFaturasEmAberto),
            'tipo': snapshot.totalFaturasEmAberto > 0 ? 'alerta' : 'neutro',
          },
        ],
      },
      {
        'titulo': 'Vale Alimentação',
        'items': [
          {
            'label': 'Saldo',
            'valor': _currency(snapshot.saldoValeAlimentacao),
            'tipo': 'positivo',
          },
          {
            'label': 'Próxima recarga',
            'valor': snapshot.dataProximaRecargaVale,
            'tipo': 'neutro',
          },
        ],
      },
      {
        'titulo': 'Previsões & Plano',
        'items': [
          {
            'label': 'Saldo previsto',
            'valor': _currency(snapshot.saldoPrevisto),
            'tipo': snapshot.saldoPrevisto < 0 ? 'alerta' : 'neutro',
          },
          {
            'label': 'Dias até negatividade',
            'valor': snapshot.previsaoDiasParaSaldoNegativo == null
                ? 'Sem risco'
                : '${snapshot.previsaoDiasParaSaldoNegativo} dias',
            'tipo':
                snapshot.previsaoDiasParaSaldoNegativo != null &&
                    snapshot.previsaoDiasParaSaldoNegativo! <= 7
                ? 'alerta'
                : 'neutro',
          },
          {
            'label': 'Gasto diário médio',
            'valor': _currency(snapshot.gastoMedioDiarioMes),
            'tipo': 'neutro',
          },
          {
            'label': 'Pode gastar por dia',
            'valor': _currency(snapshot.podeGastarPorDia),
            'tipo': 'positivo',
          },
        ],
      },
    ];
  }

  List<Map<String, dynamic>> _buildAlerts(FinancialSnapshot snapshot) {
    final alerts = <Map<String, dynamic>>[];

    if (snapshot.saldoDisponivel < 0) {
      alerts.add({
        'tipo': 'critico',
        'mensagem':
            'SALDO NEGATIVO! Você deve ${_currency(snapshot.saldoDisponivel.abs())}',
      });
    }

    final diasNegativo = snapshot.previsaoDiasParaSaldoNegativo;
    if (diasNegativo != null && diasNegativo <= 7) {
      alerts.add({
        'tipo': 'alerta',
        'mensagem': 'Seu saldo pode ficar negativo em $diasNegativo dia(s).',
      });
    }

    if (snapshot.totalContasVencendoAmanha > 0) {
      alerts.add({
        'tipo': 'alerta',
        'mensagem':
            '${snapshot.contasVencendoAmanha.length} conta(s) vencendo amanhã (${_currency(snapshot.totalContasVencendoAmanha)})',
      });
    }

    if (snapshot.percentualUsoLimiteCartao >= 0.85) {
      alerts.add({
        'tipo': 'alerta',
        'mensagem':
            'Cartão de crédito com ${(snapshot.percentualUsoLimiteCartao * 100).toStringAsFixed(0)}% de uso!',
      });
    }

    if (snapshot.despesasMes > snapshot.receitasMes) {
      final deficit = snapshot.despesasMes - snapshot.receitasMes;
      alerts.add({
        'tipo': 'alerta',
        'mensagem':
            'Despesas superam receitas em ${_currency(deficit)} este mês.',
      });
    }

    if (snapshot.totalFaturasEmAberto > snapshot.limiteCartaoDisponivel) {
      alerts.add({
        'tipo': 'critico',
        'mensagem': 'Faturas em aberto excedem limite disponível!',
      });
    }

    return alerts;
  }

  Map<String, dynamic> _buildAllData(
    FinancialSnapshot snapshot,
    List<Map<String, dynamic>> sections,
    List<Map<String, dynamic>> alerts,
  ) {
    final categoryTips = _buildCategoryBasedTips(snapshot);
    return {
      'saldoDisponivel': snapshot.saldoDisponivel,
      'economiaMes': snapshot.economiaMes,
      'receitasMes': snapshot.receitasMes,
      'receitasMesAnterior': snapshot.receitasMesAnterior,
      'despesasMes': snapshot.despesasMes,
      'despesasMesAnterior': snapshot.despesasMesAnterior,
      'percentualUsoLimite': snapshot.percentualUsoLimiteCartao,
      'saldoVale': snapshot.saldoValeAlimentacao,
      'diasParaNegativo': snapshot.previsaoDiasParaSaldoNegativo,
      'podeGastarPorDia': snapshot.podeGastarPorDia,
      'diasRestantesMes': snapshot.diasRestantesMes,
      'sections': sections,
      'alerts': alerts,
      'categoryTips': categoryTips,
    };
  }

  List<String> _buildCategoryBasedTips(FinancialSnapshot snapshot) {
    final tips = <String>[];

    if (snapshot.despesasPorCategoriaMes.isEmpty) {
      tips.add('Analise suas despesas por categoria para otimizar gastos.');
      return tips;
    }

    // Calcula média de todos os gastos por categoria
    final totalDespesas = snapshot.despesasMes;
    final totalCategorias = snapshot.despesasPorCategoriaMes.length;
    final mediaGastoPorCategoria = totalCategorias > 0
        ? totalDespesas / totalCategorias
        : 0;

    // Identifica categorias acima e abaixo da média
    final acima = <String>[];
    final abaixo = <String>[];

    for (final categoria in snapshot.despesasPorCategoriaMes) {
      if (categoria.amount > mediaGastoPorCategoria) {
        acima.add('${categoria.categoryName} (${_currency(categoria.amount)})');
      } else if (categoria.amount > 0) {
        abaixo.add(categoria.categoryName.toLowerCase());
      }
    }

    // Gera dicas contextuais
    if (acima.isNotEmpty) {
      final topoGasto = acima.first.split('(').first.trim();
      tips.add(
        'Foco: reduzir $topoGasto que está ${((acima.length / totalCategorias) * 100).toStringAsFixed(0)}% acima da média.',
      );
    }

    // Tip sobre categorias controladas
    if (abaixo.isNotEmpty && abaixo.length >= 2) {
      tips.add('Parabéns: ${abaixo.take(2).join(' e ')} estão sob controle.');
    }

    // Tip sobre distribuição de gastos
    if (totalCategorias >= 3) {
      tips.add(
        'Você gasta em $totalCategorias categorias. Consolidar pode liberar ${_currency(mediaGastoPorCategoria * 0.1)} por mês.',
      );
    }

    // Tip sobre poupança potencial
    if (abaixo.isNotEmpty) {
      final economiaMedia = mediaGastoPorCategoria * 0.15;
      tips.add(
        'Cortando 15% em cada categoria: ${_currency(economiaMedia * totalCategorias)} de economia potencial.',
      );
    }

    if (tips.isEmpty) {
      tips.add('Seus gastos estão bem distribuídos entre as categorias.');
    }

    return tips;
  }

  bool _matchesAny(String text, List<String> patterns) {
    for (final pattern in patterns) {
      if (text.contains(pattern)) return true;
    }
    return false;
  }

  String _normalize(String value) {
    final lower = value.toLowerCase();
    return lower
        .replaceAll('á', 'a')
        .replaceAll('à', 'a')
        .replaceAll('â', 'a')
        .replaceAll('ã', 'a')
        .replaceAll('é', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ô', 'o')
        .replaceAll('õ', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ç', 'c');
  }

  double? _extractAmount(String text) {
    final normalized = _normalize(text);
    final regex = RegExp(
      r'([0-9]{1,3}(?:\.[0-9]{3})*(?:,[0-9]{2})|[0-9]+(?:,[0-9]{2})|[0-9]+(?:\.[0-9]{2}))',
    );
    final match = regex.firstMatch(normalized);
    if (match == null) return null;
    final raw = match.group(1) ?? '';
    final cleaned = raw.replaceAll('.', '').replaceAll(',', '.');
    return double.tryParse(cleaned);
  }

  String _currency(double value) {
    final sign = value < 0 ? '-' : '';
    final fixed = value.abs().toStringAsFixed(2).replaceAll('.', ',');
    return '${sign}R\$ $fixed';
  }
}
