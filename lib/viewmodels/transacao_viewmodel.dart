import 'package:flutter/material.dart';

import '../models/transacao_model.dart';
import '../repositories/transacao_repository.dart';

enum PeriodoFiltro { todos, seteDias, quinzeDias, trintaDias }

class TransacaoViewModel extends ChangeNotifier {
  final TransacaoRepository _repository = TransacaoRepository();

  final List<TransacaoModel> _transacoes = [];
  List<TransacaoModel> _transacoesFiltradas = [];

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String _pesquisa = '';
  String get pesquisa => _pesquisa;

  String _tipoFiltro = 'Todos';
  String get tipoFiltro => _tipoFiltro;

  int? _categoriaFiltro;
  int? get categoriaFiltro => _categoriaFiltro;

  PeriodoFiltro _periodoFiltro = PeriodoFiltro.todos;
  PeriodoFiltro get periodoFiltro => _periodoFiltro;

  List<TransacaoModel> get transacoes => _transacoesFiltradas;

  Future<void> carregarTransacoes() async {
    _isLoading = true;
    notifyListeners();

    final transacoes = await _repository.listarTransacoes();
    _transacoesFiltradas = transacoes;
    _transacoes.clear();
    _transacoes.addAll(transacoes);

    _applyFilters();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> adicionarTransacao(TransacaoModel transacao) async {
    await _repository.inserirTransacao(transacao);
    await carregarTransacoes();
  }

  Future<void> atualizarTransacao(TransacaoModel transacao) async {
    await _repository.atualizarTransacao(transacao);
    await carregarTransacoes();
  }

  Future<void> excluirTransacao(int id) async {
    await _repository.excluirTransacao(id);
    await carregarTransacoes();
  }

  void atualizarPesquisa(String valor) {
    _pesquisa = valor.trim();
    _applyFilters();
    notifyListeners();
  }

  void atualizarTipoFiltro(String valor) {
    _tipoFiltro = valor;
    _applyFilters();
    notifyListeners();
  }

  void atualizarCategoriaFiltro(int? categoriaId) {
    _categoriaFiltro = categoriaId;
    _applyFilters();
    notifyListeners();
  }

  void atualizarPeriodoFiltro(PeriodoFiltro filtro) {
    _periodoFiltro = filtro;
    _applyFilters();
    notifyListeners();
  }

  void limparFiltros() {
    _pesquisa = '';
    _tipoFiltro = 'Todos';
    _categoriaFiltro = null;
    _periodoFiltro = PeriodoFiltro.todos;
    _applyFilters();
    notifyListeners();
  }

  void _applyFilters() {
    final query = _pesquisa.toLowerCase();

    _transacoesFiltradas = _transacoes.where((transacao) {
      if (_tipoFiltro != 'Todos' && transacao.tipo != _tipoFiltro) {
        return false;
      }

      if (_categoriaFiltro != null && transacao.categoriaId != _categoriaFiltro) {
        return false;
      }

      if (query.isNotEmpty && !transacao.descricao.toLowerCase().contains(query)) {
        return false;
      }

      if (!_matchesPeriodo(transacao)) {
        return false;
      }

      return true;
    }).toList();
  }

  bool _matchesPeriodo(TransacaoModel transacao) {
    if (_periodoFiltro == PeriodoFiltro.todos) {
      return true;
    }

    final now = DateTime.now();
    final dataTransacao = DateTime.tryParse(transacao.data);
    if (dataTransacao == null) {
      return false;
    }

    DateTime threshold;
    if (_periodoFiltro == PeriodoFiltro.seteDias) {
      threshold = now.subtract(const Duration(days: 7));
    } else if (_periodoFiltro == PeriodoFiltro.quinzeDias) {
      threshold = now.subtract(const Duration(days: 15));
    } else {
      threshold = now.subtract(const Duration(days: 30));
    }

    return dataTransacao.isAfter(threshold) || dataTransacao.isAtSameMomentAs(threshold);
  }
}
