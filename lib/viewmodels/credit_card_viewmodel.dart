import 'package:flutter/material.dart';

import '../core/services/credit_card_service.dart';
import '../models/categoria_model.dart';
import '../models/credit_card_invoice_model.dart';
import '../models/credit_card_model.dart';
import '../models/transacao_model.dart';
import '../repositories/categoria_repository.dart';
import '../repositories/credit_card_invoice_repository.dart';
import '../repositories/credit_card_repository.dart';
import '../repositories/transacao_repository.dart';

/// ViewModel do modulo de cartao de credito.
class CreditCardViewModel extends ChangeNotifier {
  final CreditCardRepository _repository;
  final CreditCardInvoiceRepository _invoiceRepository;
  final CreditCardService _service;
  final TransacaoRepository _transacaoRepository = TransacaoRepository();
  final CategoriaRepository _categoriaRepository = CategoriaRepository();
  final VoidCallback? onDashboardUpdate;
  final VoidCallback? onTransacoesUpdate;

  CreditCardViewModel({
    CreditCardRepository? repository,
    CreditCardInvoiceRepository? invoiceRepository,
    CreditCardService? service,
    this.onDashboardUpdate,
    this.onTransacoesUpdate,
  }) : _repository = repository ?? CreditCardRepository(),
       _invoiceRepository = invoiceRepository ?? CreditCardInvoiceRepository(),
       _service = service ?? CreditCardService();

  List<CreditCardModel> _cards = [];
  List<CreditCardModel> get cards => _cards;

  List<CreditCardInvoiceModel> _invoices = [];
  List<CreditCardInvoiceModel> get invoices => _invoices;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> carregarDados() async {
    _isLoading = true;
    notifyListeners();

    await _service.processarFaturasVencidas();

    _cards = await _repository.listar();
    _invoices = await _invoiceRepository.listarFaturas();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> adicionarCartao(CreditCardModel card) async {
    await _repository.inserir(card);
    await carregarDados();
    onDashboardUpdate?.call();
  }

  Future<void> atualizarCartao(CreditCardModel card) async {
    await _repository.atualizar(card);
    await carregarDados();
    onDashboardUpdate?.call();
  }

  Future<void> excluirCartao(int id) async {
    await _repository.excluir(id);
    await carregarDados();
    onDashboardUpdate?.call();
  }

  Future<void> criarFatura({
    required int cartaoId,
    required String competencia,
    required DateTime vencimento,
    double valorInicial = 0,
  }) async {
    await _service.criarFaturaManual(
      cartaoId: cartaoId,
      competencia: competencia,
      vencimento: vencimento,
      valorInicial: valorInicial,
    );
    await carregarDados();
    onDashboardUpdate?.call();
  }

  Future<void> pagarFatura({
    required int invoiceId,
    required String contaOrigem,
    double? valor,
    DateTime? dataPagamento,
  }) async {
    print('💳 [ViewModel] pagarFatura() chamado - invoiceId: $invoiceId');

    final invoice = _invoices.where((f) => f.id == invoiceId).isNotEmpty
        ? _invoices.firstWhere((f) => f.id == invoiceId)
        : await _invoiceRepository.buscarPorId(invoiceId);

    if (invoice == null) {
      print('❌ [ViewModel] Fatura não encontrada!');
      throw StateError('Fatura não encontrada.');
    }

    final valorPagamento = valor ?? invoice.saldoDevedor;
    print(
      '💰 [ViewModel] Valor a pagar: R\$ ${valorPagamento.toStringAsFixed(2)}',
    );
    print(
      '📊 [ViewModel] Saldo devedor atual: R\$ ${invoice.saldoDevedor.toStringAsFixed(2)}',
    );

    if (valorPagamento <= 0) {
      print('❌ [ViewModel] Valor inválido para pagamento!');
      throw StateError('Valor do pagamento deve ser positivo.');
    }

    try {
      print('🔄 [ViewModel] Registrando pagamento no serviço...');
      await _service.pagarFatura(
        invoiceId: invoiceId,
        contaOrigem: contaOrigem,
        dataPagamento: dataPagamento ?? DateTime.now(),
        valor: valorPagamento,
      );
      print('✅ [ViewModel] Pagamento registrado no serviço!');
    } catch (e) {
      print('❌ [ViewModel] Erro ao registrar pagamento: $e');
      rethrow;
    }

    try {
      print('📝 [ViewModel] Criando transação de pagamento...');
      final categoria = await _buscarCategoriaDespesaPadrao();
      if (categoria != null) {
        await _transacaoRepository.inserirTransacao(
          TransacaoModel(
            descricao: valorPagamento >= invoice.saldoDevedor - 0.009
                ? 'Pagamento fatura ${invoice.competencia}'
                : 'Pagamento parcial fatura ${invoice.competencia}',
            valor: valorPagamento,
            data: (dataPagamento ?? DateTime.now())
                .toIso8601String()
                .split('T')
                .first,
            categoriaId: categoria.id!,
            tipo: 'Despesa',
            formaPagamento: contaOrigem,
            origem: 'fatura',
          ),
        );
        print('✅ [ViewModel] Transação de pagamento criada!');
      } else {
        print(
          '⚠️ [ViewModel] Categoria padrão não encontrada, sem transação criada',
        );
      }
    } catch (e) {
      print('⚠️ [ViewModel] Erro ao criar transação: $e');
      // Não falha aqui, pois o pagamento já foi registrado
    }

    print('🔄 [ViewModel] Recarregando dados...');
    await carregarDados();
    print('✅ [ViewModel] Dados recarregados!');

    onDashboardUpdate?.call();
    onTransacoesUpdate?.call();
  }

  Future<void> parcelarFatura({
    required int invoiceId,
    required int quantidadeParcelas,
    required double taxaJurosMensal,
  }) async {
    await _service.parcelarSaldoDevedor(
      invoiceId: invoiceId,
      quantidadeParcelas: quantidadeParcelas,
      taxaJurosMensal: taxaJurosMensal,
    );
    await carregarDados();
    onDashboardUpdate?.call();
  }

  Future<void> excluirFatura(int invoiceId) async {
    await _service.excluirFatura(invoiceId: invoiceId);
    await carregarDados();
    onDashboardUpdate?.call();
  }

  Future<CategoriaModel?> _buscarCategoriaDespesaPadrao() async {
    final categorias = await _categoriaRepository.listar();
    final despesas = categorias.where((c) => c.tipo == 'Despesa').toList();
    if (despesas.isEmpty) return null;
    final outros = despesas
        .where((c) => c.nome.toLowerCase() == 'outros')
        .toList();
    if (outros.isNotEmpty) return outros.first;
    return despesas.first;
  }
}
