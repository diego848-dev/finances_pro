import 'package:flutter/material.dart';

import '../core/database/database_helper.dart';
import '../core/services/payment_integration_service.dart';
import '../models/transacao_model.dart';
import '../repositories/transacao_repository.dart';

enum PeriodoFiltro { todos, seteDias, quinzeDias, trintaDias }

class TransacaoViewModel extends ChangeNotifier {
  final TransacaoRepository _repository = TransacaoRepository();
  final PaymentIntegrationService _paymentIntegrationService;
  final VoidCallback? onDashboardUpdate;

  TransacaoViewModel({
    PaymentIntegrationService? paymentIntegrationService,
    this.onDashboardUpdate,
  }) : _paymentIntegrationService =
           paymentIntegrationService ?? PaymentIntegrationService();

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
    print('📝 adicionarTransacao() chamado');

    try {
      final db = await DatabaseHelper.instance.database;
      await db.transaction((txn) async {
        await _repository.inserirTransacaoComExecutor(txn, transacao);
        await _paymentIntegrationService.aplicarAoCriarTransacao(
          transacao: transacao,
          executor: txn,
        );
      });

      await carregarTransacoes();
      onDashboardUpdate?.call();
      print('✅ Transação adicionada com sucesso!');
    } catch (e) {
      print('❌ ERRO ao adicionar transação: $e');
      rethrow;
    }
  }

  Future<void> atualizarTransacao(TransacaoModel transacao) async {
    print('✏️ atualizarTransacao() chamado - ID: ${transacao.id}');

    try {
      final transacaoAntiga = await _repository.buscarPorId(transacao.id!);
      if (transacaoAntiga == null) {
        await _repository.atualizarTransacaoComExecutor(
          await DatabaseHelper.instance.database,
          transacao,
        );
        await carregarTransacoes();
        onDashboardUpdate?.call();
        return;
      }

      print(
        '📊 Transação antiga: ${transacaoAntiga.descricao} - R\$ ${transacaoAntiga.valor}',
      );
      print('📊 FoodCardId antigo: ${transacaoAntiga.foodCardId}');
      print('📊 FoodCardId novo: ${transacao.foodCardId}');
      print('📊 CartaoCreditoId antigo: ${transacaoAntiga.cartaoCreditoId}');
      print('📊 CartaoCreditoId novo: ${transacao.cartaoCreditoId}');

      final precisaReverter =
          transacaoAntiga.foodCardId != null ||
          transacaoAntiga.cartaoCreditoId != null;

      final precisaAplicar =
          transacao.foodCardId != null || transacao.cartaoCreditoId != null;

      // Caso simples: sem efeitos financeiros
      if (!precisaReverter && !precisaAplicar) {
        print('ℹ️ Não precisa reverter nem aplicar, atualizando diretamente...');
        await _repository.atualizarTransacaoComExecutor(
          await DatabaseHelper.instance.database,
          transacao,
        );
        await carregarTransacoes();
        onDashboardUpdate?.call();
        print('✅ Transação atualizada com sucesso!');
        return;
      }

      // Caso com efeitos financeiros → usa transação
      print('🔄 Processando edição com efeitos financeiros...');
      final db = await DatabaseHelper.instance.database;

      await db.transaction((txn) async {
        // Reverte os efeitos antigos (se houver)
        if (precisaReverter) {
          print('🔄 Revertendo efeitos antigos...');
          await _paymentIntegrationService.reverterAoExcluirTransacao(
            transacao: transacaoAntiga,
            executor: txn,
          );
        }

        // Atualiza a transação usando o executor da transação
        await _repository.atualizarTransacaoComExecutor(txn, transacao);

        // Aplica os novos efeitos (se houver)
        if (precisaAplicar) {
          print('🔄 Aplicando novos efeitos...');
          await _paymentIntegrationService.aplicarAoCriarTransacao(
            transacao: transacao,
            executor: txn,
          );
        }
      });

      await carregarTransacoes();
      onDashboardUpdate?.call();
      print('✅ Transação atualizada com sucesso!');
    } catch (e) {
      print('❌ ERRO ao atualizar transação: $e');
      rethrow;
    }
  }

  Future<void> excluirTransacao(int id) async {
    print('🗑️ excluirTransacao() chamado - ID: $id');

    try {
      final transacao = await _repository.buscarPorId(id);
      if (transacao == null) {
        print('❌ Transação não encontrada!');
        return;
      }

      print(
        '📊 Transação encontrada: ${transacao.descricao} - R\$ ${transacao.valor}',
      );
      print('📊 FoodCardId: ${transacao.foodCardId}');
      print('📊 CartaoCreditoId: ${transacao.cartaoCreditoId}');

      final precisaReverter =
          transacao.foodCardId != null || transacao.cartaoCreditoId != null;

      // Caso simples: sem reversão
      if (!precisaReverter) {
        print('ℹ️ Excluindo diretamente (sem transação)...');
        await _repository.excluirTransacaoComExecutor(
          await DatabaseHelper.instance.database,
          id,
        );
        await carregarTransacoes();
        onDashboardUpdate?.call();
        print('✅ Transação excluída com sucesso!');
        return;
      }

      // Caso com reversão → usa transação
      print('🔄 Excluindo com reversão de efeitos financeiros...');
      final db = await DatabaseHelper.instance.database;

      await db.transaction((txn) async {
        print('🔄 Revertendo efeitos...');
        await _paymentIntegrationService.reverterAoExcluirTransacao(
          transacao: transacao,
          executor: txn,
        );
        print('✅ Efeitos revertidos!');

        print('🗑️ Excluindo transação...');
        await _repository.excluirTransacaoComExecutor(txn, id);
        print('✅ Transação excluída!');
      });

      await carregarTransacoes();
      onDashboardUpdate?.call();
      print('✅ Transação excluída com sucesso!');
    } catch (e) {
      print('❌ ERRO ao excluir transação: $e');
      rethrow;
    }
  }

  // ==================== Filtros ====================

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

      if (_categoriaFiltro != null &&
          transacao.categoriaId != _categoriaFiltro) {
        return false;
      }

      if (query.isNotEmpty &&
          !transacao.descricao.toLowerCase().contains(query)) {
        return false;
      }

      if (!_matchesPeriodo(transacao)) {
        return false;
      }

      return true;
    }).toList();
  }

  bool _matchesPeriodo(TransacaoModel transacao) {
    if (_periodoFiltro == PeriodoFiltro.todos) return true;

    final now = DateTime.now();
    final dataTransacao = DateTime.tryParse(transacao.data);
    if (dataTransacao == null) return false;

    DateTime threshold;
    if (_periodoFiltro == PeriodoFiltro.seteDias) {
      threshold = now.subtract(const Duration(days: 7));
    } else if (_periodoFiltro == PeriodoFiltro.quinzeDias) {
      threshold = now.subtract(const Duration(days: 15));
    } else {
      threshold = now.subtract(const Duration(days: 30));
    }

    return dataTransacao.isAfter(threshold) ||
        dataTransacao.isAtSameMomentAs(threshold);
  }
}
