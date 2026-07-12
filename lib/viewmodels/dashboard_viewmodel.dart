import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/services/food_card_service.dart';
import '../models/credit_card_invoice_model.dart';
import '../models/transacao_model.dart';
import '../repositories/credit_card_invoice_repository.dart';
import '../repositories/credit_card_repository.dart';
import '../repositories/transacao_repository.dart';

class DashboardViewModel extends ChangeNotifier {
  static const String _prefShowCreditCard = 'dashboard_show_credit_card';
  static const String _prefShowFoodCard = 'dashboard_show_food_card';
  static const String _prefShowSmartIndicator =
      'dashboard_show_smart_indicator';
  static const String _prefSalarioMensal = 'dashboard_salario_mensal';
  static const String _prefLastScore = 'dashboard_last_score';

  final TransacaoRepository _transacaoRepository = TransacaoRepository();
  final CreditCardRepository _creditCardRepository = CreditCardRepository();
  final CreditCardInvoiceRepository _creditCardInvoiceRepository =
      CreditCardInvoiceRepository();
  final FoodCardService _foodCardService = FoodCardService();

  double _saldoAtual = 0.0;
  double _receitasMes = 0.0;
  double _despesasMes = 0.0;
  double _saldoPrevisto = 0.0;
  List<dynamic> _ultimosLancamentos = [];
  int _quantidadeCartoes = 0;
  double _limiteTotalCartoes = 0;
  double _limiteUtilizadoCartoes = 0;
  double _limiteDisponivelCartoes = 0;
  double _proximaFaturaValor = 0;
  String _proximoVencimentoFatura = '';
  int _quantidadeVales = 0;
  double _saldoValeAlimentacao = 0;
  double _valorProximaRecargaVale = 0;
  String _dataProximaRecargaVale = '';
  bool _showCreditCard = true;
  bool _showFoodCard = true;
  bool _showSmartIndicator = true;
  double _salarioMensal = 0.0;
  bool _isLoading = false;
  bool _isUpdating = false;

  // Novas variáveis para Contas a Pagar
  double _contasAPagar = 0.0;
  int _quantidadeContasAPagar = 0;
  String _proximoVencimentoConta = '';
  double _saldoDisponivel = 0.0;

  // 🆕 Variáveis do Potencial Financeiro
  int _financialScore = 0;
  String _financialTrend = '→';
  int _financialDifference = 0;
  String _financialStatus = 'Aguardando';
  String _financialMessage = '';

  // Getters existentes
  double get saldoAtual => _saldoAtual;
  double get receitasMes => _receitasMes;
  double get despesasMes => _despesasMes;
  double get saldoPrevisto => _saldoPrevisto;
  List<dynamic> get ultimosLancamentos => _ultimosLancamentos;
  int get quantidadeCartoes => _quantidadeCartoes;
  double get limiteTotalCartoes => _limiteTotalCartoes;
  double get limiteUtilizadoCartoes => _limiteUtilizadoCartoes;
  double get limiteDisponivelCartoes => _limiteDisponivelCartoes;
  double get proximaFaturaValor => _proximaFaturaValor;
  String get proximoVencimentoFatura => _proximoVencimentoFatura;
  int get quantidadeVales => _quantidadeVales;
  double get saldoValeAlimentacao => _saldoValeAlimentacao;
  double get valorProximaRecargaVale => _valorProximaRecargaVale;
  String get dataProximaRecargaVale => _dataProximaRecargaVale;
  bool get showCreditCard => _showCreditCard;
  bool get showFoodCard => _showFoodCard;
  bool get showSmartIndicator => _showSmartIndicator;
  double get salarioMensal => _salarioMensal;
  bool get isLoading => _isLoading;

  // Novos getters
  double get contasAPagar => _contasAPagar;
  int get quantidadeContasAPagar => _quantidadeContasAPagar;
  String get proximoVencimentoConta => _proximoVencimentoConta;
  double get saldoDisponivel => _saldoDisponivel;

  // 🆕 Getters do Potencial Financeiro
  int get financialScore => _financialScore;
  String get financialTrend => _financialTrend;
  int get financialDifference => _financialDifference;
  String get financialStatus => _financialStatus;
  String get financialMessage => _financialMessage;
  double get percentualCartao => _limiteTotalCartoes > 0
      ? (_limiteUtilizadoCartoes / _limiteTotalCartoes).clamp(0.0, 1.0)
      : 0.0;

  Future<void> carregarPreferencias() async {
    final prefs = await SharedPreferences.getInstance();
    _showCreditCard = prefs.getBool(_prefShowCreditCard) ?? true;
    _showFoodCard = prefs.getBool(_prefShowFoodCard) ?? true;
    _showSmartIndicator = prefs.getBool(_prefShowSmartIndicator) ?? true;
    _salarioMensal = prefs.getDouble(_prefSalarioMensal) ?? 0.0;
    notifyListeners();
  }

  Future<void> atualizarMostrarCartaoCredito(bool value) async {
    _showCreditCard = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefShowCreditCard, value);
    notifyListeners();
  }

  Future<void> atualizarMostrarValeAlimentacao(bool value) async {
    _showFoodCard = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefShowFoodCard, value);
    notifyListeners();
  }

  Future<void> atualizarMostrarSmartIndicator(bool value) async {
    _showSmartIndicator = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefShowSmartIndicator, value);
    notifyListeners();
  }

  Future<void> salvarSalarioMensal(double valor) async {
    _salarioMensal = valor;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_prefSalarioMensal, valor);
    notifyListeners();
  }

  /// Filtra transações que devem entrar no cálculo do SALDO
  List<TransacaoModel> _filtrarTransacoesParaSaldo(
    List<TransacaoModel> transacoes,
  ) {
    final hoje = DateTime.now();

    return transacoes.where((t) {
      // Exclui vale alimentação
      if (t.foodCardId != null) return false;

      // Para cartão de crédito, só inclui se estiver PAGO
      if (t.cartaoCreditoId != null) return t.pago == true;

      // Para outras transações:
      // - Despesas: só inclui se for paga OU se a data já passou
      // - Receitas: inclui sempre
      if (t.tipo == 'Despesa') {
        final data = DateTime.tryParse(t.data);
        if (data == null) return false;

        // Só inclui se: pago = true OU data <= hoje (já venceu)
        return t.pago || !data.isAfter(hoje);
      }

      // Receitas entram sempre
      return true;
    }).toList();
  }

  /// Filtra transações que são CONTAS A PAGAR (despesas futuras)
  List<TransacaoModel> _filtrarContasAPagar(List<TransacaoModel> transacoes) {
    final hoje = DateTime.now();

    return transacoes.where((t) {
      // Apenas despesas
      if (t.tipo != 'Despesa') return false;

      // Exclui cartão de crédito
      if (t.cartaoCreditoId != null) return false;

      // Exclui vale alimentação
      if (t.foodCardId != null) return false;

      // Verifica se a data é futura
      final data = DateTime.tryParse(t.data);
      if (data == null) return false;

      // Inclui contas com data > hoje (futura), NÃO pagas E NÃO lançadas
      // E que NÃO sejam lançamentos automáticos
      return data.isAfter(hoje) &&
          !t.pago &&
          !t.lancado &&
          t.origem != 'automatico_vencimento';
    }).toList();
  }

  /// Verifica e lança automaticamente as contas que venceram
  Future<void> _processarVencimentos() async {
    final hoje = DateTime.now();
    final hojeStr = hoje.toIso8601String().substring(0, 10);

    print('📊 _processarVencimentos() iniciado');
    print('📊 Data de hoje: $hojeStr');

    // USAR UMA ÚNICA TRANSAÇÃO para TODAS as operações
    final db = await _transacaoRepository.databaseHelper.database;

    await db.transaction((txn) async {
      // Busca as transações DENTRO da transação
      final transacoes = await _transacaoRepository.listarTransacoesComExecutor(
        txn,
      );

      print('📊 Total de transações: ${transacoes.length}');

      // Busca contas que venceram (data < hoje, NÃO pagas e NÃO lançadas)
      final contasVencidas = transacoes.where((t) {
        if (t.tipo != 'Despesa') return false;
        if (t.cartaoCreditoId != null) return false;
        if (t.foodCardId != null) return false;
        if (t.pago) return false;
        if (t.lancado) return false;

        final data = DateTime.tryParse(t.data);
        if (data == null) return false;

        // IGNORA transações MANUAIS com data <= hoje
        if (t.origem == 'manual' && !data.isAfter(hoje)) {
          print(
            '⚠️ Ignorando transação manual com data <= hoje: ${t.descricao}',
          );
          return false;
        }

        return data.isBefore(hoje);
      }).toList();

      if (contasVencidas.isEmpty) {
        print('📊 Nenhuma conta vencida para processar');
        return;
      }

      print('📊 Contas vencidas encontradas: ${contasVencidas.length}');

      for (var conta in contasVencidas) {
        try {
          print(
            '🔍 Processando conta vencida: ${conta.descricao} - ID: ${conta.id}',
          );

          // Verifica se já existe um lançamento automático para esta conta
          final jaLancado = await _transacaoRepository
              .existeLancamentoAutomaticoNaDataComExecutor(
                executor: txn,
                descricao: '🔁 ${conta.descricao} (vencimento)',
                categoriaId: conta.categoriaId,
                tipo: conta.tipo,
                dataReferencia: hojeStr,
              );

          if (jaLancado) {
            print(
              '⚠️ Lançamento já existe para: ${conta.descricao} na data $hojeStr',
            );
            // Marca como lançado para evitar futuro
            final contaAtualizada = conta.copyWith(lancado: true);
            await _transacaoRepository.atualizarTransacaoComExecutor(
              txn,
              contaAtualizada,
            );
            continue;
          }

          // 1️⃣ Marca a conta original como LANÇADA
          final contaAtualizada = conta.copyWith(lancado: true);
          await _transacaoRepository.atualizarTransacaoComExecutor(
            txn,
            contaAtualizada,
          );
          print('✅ Conta original marcada como lançada');

          // 2️⃣ CRIA uma nova transação com a data de hoje
          final novoLancamento = TransacaoModel(
            descricao: '🔁 ${conta.descricao} (vencimento)',
            valor: conta.valor,
            data: hojeStr,
            categoriaId: conta.categoriaId,
            tipo: conta.tipo,
            formaPagamento: conta.formaPagamento,
            origem: 'automatico_vencimento',
            pago: true,
            recorrente: false,
            lancado: false,
          );

          await _transacaoRepository.inserirTransacaoComExecutor(
            txn,
            novoLancamento,
          );
          print(
            '✅ Conta lançada automaticamente: ${conta.descricao} - R\$ ${conta.valor}',
          );
        } catch (e) {
          print('❌ Erro ao lançar conta: ${conta.descricao} - $e');
        }
      }
    });

    print('📊 _processarVencimentos() finalizado');
  }

  /// Gera a lista de lançamentos com agrupamento por mês e ano
  List<dynamic> _gerarListaLancamentos(List<TransacaoModel> transacoes) {
    final List<dynamic> resultado = [];

    if (transacoes.isEmpty) return resultado;

    final transacoesOrdenadas = List<TransacaoModel>.from(transacoes)
      ..sort((a, b) => b.data.compareTo(a.data));

    final Map<String, List<TransacaoModel>> transacoesPorMes = {};

    for (var t in transacoesOrdenadas) {
      final data = DateTime.tryParse(t.data);
      if (data == null) continue;

      final chave = '${data.year}-${data.month.toString().padLeft(2, '0')}';
      if (!transacoesPorMes.containsKey(chave)) {
        transacoesPorMes[chave] = [];
      }
      transacoesPorMes[chave]!.add(t);
    }

    final Map<int, List<TransacaoModel>> transacoesPorAno = {};
    for (var t in transacoesOrdenadas) {
      final data = DateTime.tryParse(t.data);
      if (data == null) continue;

      if (!transacoesPorAno.containsKey(data.year)) {
        transacoesPorAno[data.year] = [];
      }
      transacoesPorAno[data.year]!.add(t);
    }

    final now = DateTime.now();
    final mesAtual = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    final mesesOrdenados = transacoesPorMes.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    for (var mes in mesesOrdenados) {
      final transacoesDoMes = transacoesPorMes[mes]!;

      final dataAtual = DateTime.now();
      final trintaDiasAtras = dataAtual.subtract(const Duration(days: 30));

      for (var t in transacoesDoMes) {
        final dataTransacao = DateTime.tryParse(t.data);
        if (dataTransacao != null && dataTransacao.isAfter(trintaDiasAtras)) {
          resultado.add(t);
        }
      }

      if (mes != mesAtual || transacoesDoMes.isNotEmpty) {
        final totalDespesas = transacoesDoMes
            .where((t) => t.tipo == 'Despesa')
            .fold(0.0, (sum, t) => sum + t.valor);

        final totalReceitas = transacoesDoMes
            .where((t) => t.tipo == 'Receita')
            .fold(0.0, (sum, t) => sum + t.valor);

        if (totalDespesas > 0 || totalReceitas > 0) {
          final partes = mes.split('-');
          final ano = int.parse(partes[0]);
          final mesNum = int.parse(partes[1]);

          const mesesNomes = [
            'Janeiro',
            'Fevereiro',
            'Março',
            'Abril',
            'Maio',
            'Junho',
            'Julho',
            'Agosto',
            'Setembro',
            'Outubro',
            'Novembro',
            'Dezembro',
          ];

          final nomeMes = mesesNomes[mesNum - 1];

          resultado.add({
            'tipo': 'resumo_mes',
            'titulo': '$nomeMes $ano',
            'valor': totalDespesas - totalReceitas,
            'totalDespesas': totalDespesas,
            'totalReceitas': totalReceitas,
            'mes': mes,
          });
        }
      }
    }

    final anosOrdenados = transacoesPorAno.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    for (var ano in anosOrdenados) {
      final transacoesDoAno = transacoesPorAno[ano]!;

      final totalDespesas = transacoesDoAno
          .where((t) => t.tipo == 'Despesa')
          .fold(0.0, (sum, t) => sum + t.valor);

      final totalReceitas = transacoesDoAno
          .where((t) => t.tipo == 'Receita')
          .fold(0.0, (sum, t) => sum + t.valor);

      if (totalDespesas > 0 || totalReceitas > 0) {
        resultado.add({
          'tipo': 'resumo_ano',
          'titulo': ano.toString(),
          'valor': totalDespesas - totalReceitas,
          'totalDespesas': totalDespesas,
          'totalReceitas': totalReceitas,
          'ano': ano,
        });
      }
    }

    return resultado;
  }

  /// Processa vencimentos automáticos (chamado apenas na inicialização)
  Future<void> processarVencimentos() async {
    print('📊 processarVencimentos() iniciado (inicialização)');
    await _processarVencimentos();
    print('📊 processarVencimentos() finalizado');
  }

  /// 🆕 Calcula o Potencial Financeiro
  void _calcularPotencialFinanceiro() {
    // 1. Relação Receita × Despesas (45%)
    final relacaoReceitaDespesa = _receitasMes > 0
        ? (_receitasMes - _despesasMes) / _receitasMes
        : 0.0;
    final scoreRelacao = (relacaoReceitaDespesa.clamp(0.0, 1.0) * 45).round();

    // 2. Economia do mês (20%)
    final economia = _receitasMes - _despesasMes;
    final scoreEconomia = economia > 0
        ? ((economia / _receitasMes).clamp(0.0, 1.0) * 20).round()
        : 0;

    // 3. Reserva financeira (15%)
    final reserva = _saldoAtual > 0
        ? (_saldoAtual / _receitasMes).clamp(0.0, 1.0)
        : 0.0;
    final scoreReserva = (reserva * 15).round();

    // 4. Utilização do cartão de crédito (10%)
    final usoCartao = _limiteTotalCartoes > 0
        ? (1 - (_limiteUtilizadoCartoes / _limiteTotalCartoes).clamp(0.0, 1.0))
        : 1.0;
    final scoreCartao = (usoCartao * 10).round();

    // 5. Contas futuras e vencidas (5%)
    final totalContas = _contasAPagar + _quantidadeContasAPagar * 10;
    final scoreContas = totalContas > 0
        ? ((1 - (totalContas / (_receitasMes + 1))).clamp(0.0, 1.0) * 5).round()
        : 5;

    // 6. Benefícios (Vale-Alimentação) (5%)
    final beneficio = _saldoValeAlimentacao > 0
        ? ((_saldoValeAlimentacao / (_receitasMes + 1)).clamp(0.0, 1.0) * 5)
              .round()
        : 0;

    // Soma total (máximo 100)
    _financialScore =
        (scoreRelacao +
                scoreEconomia +
                scoreReserva +
                scoreCartao +
                scoreContas +
                beneficio)
            .clamp(0, 100);

    // Status
    if (_financialScore >= 90) {
      _financialStatus = 'Excelente';
    } else if (_financialScore >= 75) {
      _financialStatus = 'Muito Bom';
    } else if (_financialScore >= 60) {
      _financialStatus = 'Bom';
    } else if (_financialScore >= 40) {
      _financialStatus = 'Atenção';
    } else {
      _financialStatus = 'Crítico';
    }

    // Mensagem explicativa
    _financialMessage = _gerarMensagem(
      scoreRelacao: scoreRelacao,
      scoreEconomia: scoreEconomia,
      scoreReserva: scoreReserva,
      scoreCartao: scoreCartao,
      scoreContas: scoreContas,
      beneficio: beneficio,
    );

    // Carrega score anterior para calcular tendência
    _calcularTendencia();
  }

  /// 🆕 Calcula a tendência comparando com o mês anterior
  void _calcularTendencia() async {
    final prefs = await SharedPreferences.getInstance();
    final scoreAnterior = prefs.getInt(_prefLastScore) ?? _financialScore;

    _financialDifference = _financialScore - scoreAnterior;

    if (_financialDifference > 0) {
      _financialTrend = '↗';
    } else if (_financialDifference < 0) {
      _financialTrend = '↘';
    } else {
      _financialTrend = '→';
    }

    // Salva o score atual para próxima comparação
    await prefs.setInt(_prefLastScore, _financialScore);
  }

  /// 🆕 Gera a mensagem explicativa
  String _gerarMensagem({
    required int scoreRelacao,
    required int scoreEconomia,
    required int scoreReserva,
    required int scoreCartao,
    required int scoreContas,
    required int beneficio,
  }) {
    final fatores = <String>[];

    if (scoreRelacao < 20) {
      fatores.add('💰 Suas despesas estão comprometendo muito da sua renda.');
    } else if (scoreRelacao >= 30) {
      fatores.add('💰 Boa relação entre receitas e despesas.');
    }

    if (scoreEconomia < 10) {
      fatores.add('📉 Você está economizando pouco este mês.');
    } else if (scoreEconomia >= 15) {
      fatores.add('📈 Ótima economia este mês!');
    }

    if (scoreReserva < 5) {
      fatores.add('🏦 Sua reserva financeira está baixa.');
    } else if (scoreReserva >= 10) {
      fatores.add('🏦 Boa reserva financeira acumulada.');
    }

    if (scoreCartao < 5) {
      fatores.add('💳 Seu cartão está muito comprometido.');
    } else if (scoreCartao >= 8) {
      fatores.add('💳 Bom uso do cartão de crédito.');
    }

    if (scoreContas < 3 && _contasAPagar > 0) {
      fatores.add('📋 Você tem contas a pagar que precisam de atenção.');
    }

    if (beneficio > 0) {
      fatores.add('🍽️ O vale-alimentação está contribuindo positivamente.');
    }

    if (fatores.isEmpty) {
      return '✅ Continue assim! Sua saúde financeira está equilibrada.';
    }

    return fatores.join(' ');
  }

  Future<void> carregarDashboard() async {
    // Evita múltiplas chamadas simultâneas
    if (_isUpdating) {
      print('⚠️ Dashboard já está sendo atualizado, ignorando...');
      return;
    }

    _isUpdating = true;
    _isLoading = true;
    notifyListeners();

    try {
      print('🔄 DashboardViewModel.carregarDashboard() iniciado');

      final hoje = DateTime.now();

      // REMOVIDO: _processarVencimentos() NÃO é mais chamado aqui
      // await _processarVencimentos();

      final transacoes = await _transacaoRepository.listarTransacoes();

      // Usa o filtro corrigido para o saldo
      final transacoesParaSaldo = _filtrarTransacoesParaSaldo(transacoes);

      final receitasSaldo = transacoesParaSaldo
          .where((t) => t.tipo == 'Receita')
          .toList();
      final despesasSaldo = transacoesParaSaldo
          .where((t) => t.tipo == 'Despesa')
          .toList();
      _saldoAtual = _sum(receitasSaldo) - _sum(despesasSaldo);

      // Calcula CONTAS A PAGAR (apenas futuras)
      final contasAPagar = _filtrarContasAPagar(transacoes);
      _contasAPagar = _sum(contasAPagar);
      _quantidadeContasAPagar = contasAPagar.length;

      // Próximo vencimento
      if (contasAPagar.isNotEmpty) {
        final contasOrdenadas = contasAPagar.toList()
          ..sort((a, b) => a.data.compareTo(b.data));
        _proximoVencimentoConta = contasOrdenadas.first.data;
      } else {
        _proximoVencimentoConta = '';
      }

      // Saldo Disponível = Saldo Atual - Contas a Pagar
      _saldoDisponivel = _saldoAtual - _contasAPagar;

      final receitasMesSaldo = transacoesParaSaldo
          .where((t) => t.tipo == 'Receita')
          .where((t) {
            final data = DateTime.tryParse(t.data);
            return data != null &&
                data.year == hoje.year &&
                data.month == hoje.month;
          })
          .toList();
      _receitasMes = _sum(receitasMesSaldo);

      final todasDespesasMes = transacoes
          .where((t) => t.tipo == 'Despesa')
          .where((t) {
            final data = DateTime.tryParse(t.data);
            return data != null &&
                data.year == hoje.year &&
                data.month == hoje.month;
          })
          .toList();
      _despesasMes = _sum(todasDespesasMes);

      final receitasFuturas = transacoesParaSaldo
          .where((t) => t.tipo == 'Receita' && _isDataFutura(t.data))
          .toList();
      final despesasFuturas = transacoesParaSaldo
          .where((t) => t.tipo == 'Despesa' && _isDataFutura(t.data))
          .toList();
      _saldoPrevisto = _sum(receitasFuturas) - _sum(despesasFuturas);

      _ultimosLancamentos = _gerarListaLancamentos(transacoes);

      final cards = await _creditCardRepository.listarAtivos();
      final resumoLimites = await _creditCardRepository.resumirLimites();
      final proximaFatura = await _creditCardInvoiceRepository.proximaFatura();
      final resumoVale = await _foodCardService.resumoDashboard();

      _quantidadeCartoes = cards.length;
      _limiteTotalCartoes = resumoLimites['total'] ?? 0;
      _limiteUtilizadoCartoes = resumoLimites['utilizado'] ?? 0;
      _limiteDisponivelCartoes = resumoLimites['disponivel'] ?? 0;

      _proximaFaturaValor = _valorFaturaAberta(proximaFatura);
      _proximoVencimentoFatura = proximaFatura?.vencimento ?? '';

      _quantidadeVales = resumoVale['quantidade'] as int? ?? 0;
      _saldoValeAlimentacao = resumoVale['saldoAtual'] as double? ?? 0;
      _valorProximaRecargaVale =
          resumoVale['valorProximaRecarga'] as double? ?? 0;
      _dataProximaRecargaVale =
          resumoVale['dataProximaRecarga'] as String? ?? '';

      // 🆕 Calcula o Potencial Financeiro
      _calcularPotencialFinanceiro();

      _isLoading = false;
      _isUpdating = false;
      notifyListeners();
      print('✅ Dashboard recarregado com sucesso! Score: $_financialScore');
    } catch (e) {
      print('❌ Erro ao carregar dashboard: $e');
      _isLoading = false;
      _isUpdating = false;
      notifyListeners();
    }
  }

  bool _isDataFutura(String dataStr) {
    final data = DateTime.tryParse(dataStr);
    if (data == null) return false;
    final hoje = DateTime.now();
    return data.isAfter(hoje);
  }

  double _valorFaturaAberta(CreditCardInvoiceModel? invoice) {
    if (invoice == null) return 0;
    return invoice.saldoDevedor;
  }

  double _sum(List<TransacaoModel> list) {
    return list.fold(0.0, (total, item) => total + item.valor);
  }
}
