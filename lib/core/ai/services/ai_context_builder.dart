import '../models/financial_ai_models.dart';

class AIContextBuilder {
  AIContext build(FinancialSnapshot snapshot) {
    final structured = <String, dynamic>{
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
      'despesasPorCategoriaMes': snapshot.despesasPorCategoriaMes
          .map(
            (item) => {
              'id': item.categoryId,
              'nome': item.categoryName,
              'valor': item.amount,
            },
          )
          .toList(),
      'variacaoCategoriasMes': snapshot.variacaoCategoriasMes,
      'economiaPorMesAno': snapshot.economiaPorMesAno,
      'metaEconomiaMensal': snapshot.metaEconomiaMensal,
      'saldoPrevistoAmanha': snapshot.projectedTomorrow,
      'saldoPrevisto7Dias': snapshot.projected7Days,
      'saldoPrevisto15Dias': snapshot.projected15Days,
      'saldoPrevistoFimDoMes': snapshot.projectedEndOfMonth,
      'proximaDataSalario': snapshot.nextSalaryDate,
      'valorProximoSalario': snapshot.nextSalaryAmount,
    };

    const instruction =
        'Você é um assistente financeiro educado, natural, objetivo, profissional, amigável e incentivador. '
        'Use somente dados do contexto recebido. Nunca invente valores. '
        'Se faltar informação, diga claramente que não há dados suficientes. '
        'Mantenha respostas curtas no cartão e respostas completas no chat.';

    return AIContext(
      snapshot: snapshot,
      structured: structured,
      systemInstruction: instruction,
    );
  }
}
