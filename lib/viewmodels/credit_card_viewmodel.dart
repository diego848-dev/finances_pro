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
  })  : _repository = repository ?? CreditCardRepository(),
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

  Future<void> pagarFatura({
    required int invoiceId,
    required String contaOrigem,
  }) async {
    final invoice = _invoices.where((f) => f.id == invoiceId).isNotEmpty
        ? _invoices.firstWhere((f) => f.id == invoiceId)
        : await _invoiceRepository.buscarPorId(invoiceId);

    await _service.pagarFatura(
      invoiceId: invoiceId,
      contaOrigem: contaOrigem,
      dataPagamento: DateTime.now(),
    );

    if (invoice != null && invoice.valorTotal > 0) {
      final categoria = await _buscarCategoriaDespesaPadrao();
      if (categoria != null) {
        await _transacaoRepository.inserirTransacao(
          TransacaoModel(
            descricao: 'Pagamento fatura ${invoice.competencia}',
            valor: invoice.valorTotal,
            data: DateTime.now().toIso8601String().split('T').first,
            categoriaId: categoria.id!,
            tipo: 'Despesa',
            formaPagamento: contaOrigem,
            origem: 'fatura',
          ),
        );
      }
    }

    await carregarDados();
    onDashboardUpdate?.call();
    onTransacoesUpdate?.call();
  }

  Future<CategoriaModel?> _buscarCategoriaDespesaPadrao() async {
    final categorias = await _categoriaRepository.listar();
    final despesas = categorias.where((c) => c.tipo == 'Despesa').toList();
    if (despesas.isEmpty) return null;
    final outros = despesas.where((c) => c.nome.toLowerCase() == 'outros').toList();
    if (outros.isNotEmpty) return outros.first;
    return despesas.first;
  }
}
