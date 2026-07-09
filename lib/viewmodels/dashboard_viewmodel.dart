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
  static const String _prefShowSmartIndicator = 'dashboard_show_smart_indicator';
  static const String _prefSalarioMensal = 'dashboard_salario_mensal';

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
  List<TransacaoModel> _filtrarTransacoesParaSaldo(List<TransacaoModel> transacoes) {
    return transacoes.where((t) {
      if (t.foodCardId != null) return false;
      if (t.cartaoCreditoId != null) return t.pago == true;
      return true;
    }).toList();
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
    
    final mesesOrdenados = transacoesPorMes.keys.toList()..sort((a, b) => b.compareTo(a));
    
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
            'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho',
            'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro'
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

    final anosOrdenados = transacoesPorAno.keys.toList()..sort((a, b) => b.compareTo(a));
    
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

  Future<void> carregarDashboard() async {
    _isLoading = true;
    notifyListeners();

    final hoje = DateTime.now();
    final transacoes = await _transacaoRepository.listarTransacoes();

    final transacoesParaSaldo = _filtrarTransacoesParaSaldo(transacoes);
    
    final receitasSaldo = transacoesParaSaldo.where((t) => t.tipo == 'Receita').toList();
    final despesasSaldo = transacoesParaSaldo.where((t) => t.tipo == 'Despesa').toList();
    _saldoAtual = _sum(receitasSaldo) - _sum(despesasSaldo);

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
    _valorProximaRecargaVale = resumoVale['valorProximaRecarga'] as double? ?? 0;
    _dataProximaRecargaVale = resumoVale['dataProximaRecarga'] as String? ?? '';

    _isLoading = false;
    notifyListeners();
  }

  bool _isDataFutura(String dataStr) {
    final data = DateTime.tryParse(dataStr);
    if (data == null) return false;
    final hoje = DateTime.now();
    return data.isAfter(hoje);
  }

  double _valorFaturaAberta(CreditCardInvoiceModel? invoice) {
    if (invoice == null) return 0;
    if (invoice.status == CreditCardInvoiceStatus.paga) return 0;
    return invoice.valorTotal;
  }

  double _sum(List<TransacaoModel> list) {
    return list.fold(0.0, (total, item) => total + item.valor);
  }
}