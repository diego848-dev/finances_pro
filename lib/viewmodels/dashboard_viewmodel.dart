import 'package:flutter/material.dart';

import '../models/transacao_model.dart';
import '../repositories/transacao_repository.dart';

class DashboardViewModel extends ChangeNotifier {
  final TransacaoRepository _transacaoRepository = TransacaoRepository();

  double _saldoAtual = 0.0;
  double _receitasMes = 0.0;
  double _despesasMes = 0.0;
  double _saldoPrevisto = 0.0;
  List<TransacaoModel> _ultimosLancamentos = [];
  bool _isLoading = false;

  double get saldoAtual => _saldoAtual;
  double get receitasMes => _receitasMes;
  double get despesasMes => _despesasMes;
  double get saldoPrevisto => _saldoPrevisto;
  List<TransacaoModel> get ultimosLancamentos => _ultimosLancamentos;
  bool get isLoading => _isLoading;

  Future<void> carregarDashboard() async {
    _isLoading = true;
    notifyListeners();

    final hoje = DateTime.now();
    final transacoes = await _transacaoRepository.listarTransacoes();

    final receitas = transacoes.where((t) => t.tipo == 'Receita').toList();
    final despesas = transacoes.where((t) => t.tipo == 'Despesa').toList();

    _saldoAtual = _sum(receitas) - _sum(despesas);
    _receitasMes = _sum(_filtrarMes(receitas, hoje));
    _despesasMes = _sum(_filtrarMes(despesas, hoje));
    _saldoPrevisto =
        _sum(_filtrarFuturas(receitas)) - _sum(_filtrarFuturas(despesas));
    _ultimosLancamentos = await _transacaoRepository.listarUltimos(5);

    _isLoading = false;
    notifyListeners();
  }

  double _sum(List<TransacaoModel> list) {
    return list.fold(0.0, (total, item) => total + item.valor);
  }

  List<TransacaoModel> _filtrarMes(
      List<TransacaoModel> list, DateTime hoje) {
    return list.where((t) {
      final data = DateTime.tryParse(t.data);
      return data != null &&
          data.year == hoje.year &&
          data.month == hoje.month;
    }).toList();
  }

  List<TransacaoModel> _filtrarFuturas(List<TransacaoModel> list) {
    final hoje = DateTime.now();
    return list.where((t) {
      final data = DateTime.tryParse(t.data);
      return data != null && data.isAfter(hoje);
    }).toList();
  }
}
