import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/pagamento_tipo.dart';
import '../../core/services/receipt_scanner_service.dart';
import '../../models/categoria_model.dart';
import '../../models/receipt_scan_result.dart';
import '../../models/transacao_model.dart';
import '../../viewmodels/categoria_viewmodel.dart';
import '../../viewmodels/credit_card_viewmodel.dart';
import '../../viewmodels/food_card_viewmodel.dart';
import '../../viewmodels/transacao_viewmodel.dart';

enum TipoTransacao {
  receita,
  despesa;

  String get dbValue => this == TipoTransacao.receita ? 'Receita' : 'Despesa';
}

class NovaTransacaoPage extends StatefulWidget {
  const NovaTransacaoPage({super.key, this.transacao, this.tipoInicial});

  final TransacaoModel? transacao;
  final TipoTransacao? tipoInicial;

  @override
  State<NovaTransacaoPage> createState() => _NovaTransacaoPageState();
}

class _NovaTransacaoPageState extends State<NovaTransacaoPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _descricaoController = TextEditingController();
  final TextEditingController _valorController = TextEditingController();
  final TextEditingController _dataController = TextEditingController();
  final TextEditingController _parcelasController = TextEditingController(
    text: '1',
  );

  String _tipo = 'Despesa';
  PagamentoTipo _pagamentoTipo = PagamentoTipo.pix;
  int? _categoriaSelecionada;
  int? _cartaoCreditoId;
  int? _foodCardId;
  DateTime _dataSelecionada = DateTime.now();
  final ReceiptScannerService _scannerService = ReceiptScannerService();
  bool _isScanning = false;
  bool _preenchidoPorNotaFiscal = false;

  bool get _isEditing => widget.transacao != null;
  bool get _tipoFixo => widget.tipoInicial != null && !_isEditing;

  @override
  void initState() {
    super.initState();

    if (_isEditing) {
      final transacao = widget.transacao!;
      _descricaoController.text = transacao.descricao;
      _valorController.text = transacao.valor.toStringAsFixed(2);
      _tipo = transacao.tipo;
      _pagamentoTipo = pagamentoTipoFromDb(transacao.formaPagamento);
      _categoriaSelecionada = transacao.categoriaId;
      _cartaoCreditoId = transacao.cartaoCreditoId;
      _foodCardId = transacao.foodCardId;
      _parcelasController.text = transacao.quantidadeParcelas.toString();
      _dataSelecionada = DateTime.tryParse(transacao.data) ?? DateTime.now();
    } else if (widget.tipoInicial != null) {
      _tipo = widget.tipoInicial!.dbValue;
    }

    _dataController.text = _formatarData(_dataSelecionada);
  }

  @override
  void dispose() {
    _descricaoController.dispose();
    _valorController.dispose();
    _dataController.dispose();
    _parcelasController.dispose();
    _scannerService.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final categoriaId = _categoriaSelecionada;
    if (categoriaId == null) {
      return;
    }

    final valor =
        double.tryParse(_valorController.text.replaceAll(',', '.')) ?? 0;
    if (valor <= 0) {
      return;
    }

    final quantidadeParcelas = int.tryParse(_parcelasController.text) ?? 1;
    if (_pagamentoTipo == PagamentoTipo.credito && quantidadeParcelas <= 0) {
      return;
    }

    final dataFormatada = _formatarData(_dataSelecionada);

    final transacao = TransacaoModel(
      id: widget.transacao?.id,
      descricao: _descricaoController.text.trim(),
      valor: valor,
      data: dataFormatada,
      categoriaId: categoriaId,
      tipo: _tipo,
      formaPagamento: _pagamentoTipo.dbValue,
      cartaoCreditoId: _pagamentoTipo == PagamentoTipo.credito
          ? _cartaoCreditoId
          : null,
      foodCardId: _pagamentoTipo == PagamentoTipo.cartaoAlimentacao
          ? _foodCardId
          : null,
      quantidadeParcelas: _pagamentoTipo == PagamentoTipo.credito
          ? quantidadeParcelas
          : 1,
      origem: _preenchidoPorNotaFiscal ? 'nota_fiscal' : 'manual',
    );

    final viewModel = context.read<TransacaoViewModel>();
    try {
      if (_isEditing) {
        await viewModel.atualizarTransacao(transacao);
      } else {
        await viewModel.adicionarTransacao(transacao);
      }

      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      // Exibe ao usuário o motivo pelo qual a transação não foi adicionada
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao salvar transação: ${e.toString()}')),
      );
    }
  }

  String _formatarData(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final ano = data.year.toString();
    return '$ano-$mes-$dia';
  }

  Future<void> _selecionarData() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _dataSelecionada,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (data == null) return;
    if (!mounted) return;
    setState(() {
      _dataSelecionada = data;
      _dataController.text = _formatarData(_dataSelecionada);
    });
  }

  List<CategoriaModel> _categoriasFiltradas(List<CategoriaModel> categorias) {
    return categorias.where((c) => c.tipo == _tipo).toList();
  }

  Future<void> _mostrarOpcoesEscanear() async {
    final source = await showModalBottomSheet<ReceiptImageSource>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Tirar foto'),
                onTap: () =>
                    Navigator.of(context).pop(ReceiptImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Escolher da galeria'),
                onTap: () =>
                    Navigator.of(context).pop(ReceiptImageSource.gallery),
              ),
            ],
          ),
        );
      },
    );

    if (source == null || !mounted) return;
    await _escanearNota(source);
  }

  Future<void> _escanearNota(ReceiptImageSource source) async {
    setState(() => _isScanning = true);

    try {
      final categorias = context
          .read<CategoriaViewModel>()
          .categorias
          .where((c) => c.tipo == 'Despesa')
          .toList();

      final resultado = await _scannerService.escanear(
        source: source,
        categorias: categorias,
      );

      if (!mounted || resultado == null) return;

      _aplicarResultadoScan(resultado);

      final confianca = resultado.confiancaGeral;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            confianca > 0
                ? 'Nota identificada (${(confianca * 100).toStringAsFixed(0)}% de confiança). Revise os dados antes de salvar.'
                : 'Dados extraídos da nota. Revise antes de salvar.',
          ),
        ),
      );
    } on ReceiptScannerException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao processar a nota fiscal: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isScanning = false);
      }
    }
  }

  void _aplicarResultadoScan(ReceiptScanResult resultado) {
    setState(() {
      _preenchidoPorNotaFiscal = true;

      final descricao = (resultado.descricao ?? '').trim().isNotEmpty
          ? resultado.descricao!.trim()
          : (resultado.estabelecimento ?? '').trim();
      if (descricao.isNotEmpty) {
        _descricaoController.text = descricao;
      }

      if (resultado.valor != null && resultado.valor! > 0) {
        _valorController.text = resultado.valor!.toStringAsFixed(2);
      }

      if (resultado.data != null) {
        _dataSelecionada = resultado.data!;
        _dataController.text = _formatarData(_dataSelecionada);
      }

      if (resultado.categoriaIdSugerida != null) {
        _categoriaSelecionada = resultado.categoriaIdSugerida;
      }
    });
  }

  String get _titulo {
    if (_isEditing) {
      return _tipo == 'Receita' ? 'Editar Receita' : 'Editar Gasto';
    }
    if (_tipoFixo) {
      return _tipo == 'Receita' ? 'Nova Receita' : 'Novo Gasto';
    }
    return 'Nova Transação';
  }

  @override
  Widget build(BuildContext context) {
    final categorias = context.watch<CategoriaViewModel>().categorias;
    final creditCards = context.watch<CreditCardViewModel>().cards;
    final foodCards = context.watch<FoodCardViewModel>().cards;
    final categoriasFiltradas = _categoriasFiltradas(categorias);

    return Scaffold(
      appBar: AppBar(title: Text(_titulo)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _descricaoController,
                decoration: const InputDecoration(
                  labelText: 'Descrição',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Informe a descrição';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _valorController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9,\.]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Valor',
                  border: OutlineInputBorder(),
                  prefixText: 'R\$ ',
                ),
                validator: (value) {
                  final parsed = double.tryParse(
                    value?.replaceAll(',', '.') ?? '',
                  );
                  if (parsed == null || parsed <= 0) {
                    return 'Informe um valor positivo';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _dataController,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Data',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
                onTap: _selecionarData,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<PagamentoTipo>(
                key: ValueKey('fp_${_pagamentoTipo.dbValue}'),
                initialValue: _pagamentoTipo,
                decoration: const InputDecoration(
                  labelText: 'Meio de pagamento',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: PagamentoTipo.pix,
                    child: Text('Pix'),
                  ),
                  DropdownMenuItem(
                    value: PagamentoTipo.credito,
                    child: Text('Credito'),
                  ),
                  DropdownMenuItem(
                    value: PagamentoTipo.debito,
                    child: Text('Debito'),
                  ),
                  DropdownMenuItem(
                    value: PagamentoTipo.dinheiro,
                    child: Text('Dinheiro'),
                  ),
                  DropdownMenuItem(
                    value: PagamentoTipo.cartaoAlimentacao,
                    child: Text('Cartao Alimentacao'),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _pagamentoTipo = value;
                    _cartaoCreditoId = null;
                    _foodCardId = null;
                    _parcelasController.text = '1';
                  });
                },
              ),
              if (_tipo == 'Despesa' &&
                  _pagamentoTipo == PagamentoTipo.credito) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: _cartaoCreditoId,
                  decoration: const InputDecoration(
                    labelText: 'Selecionar Cartao',
                    border: OutlineInputBorder(),
                  ),
                  items: creditCards
                      .where((c) => c.ativo)
                      .map(
                        (card) => DropdownMenuItem<int>(
                          value: card.id,
                          child: Text(card.nome),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _cartaoCreditoId = value;
                    });
                  },
                  validator: (value) {
                    if (value == null) return 'Selecione o cartao';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _parcelasController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Quantidade de parcelas (1 = a vista)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final quantidade = int.tryParse(value ?? '');
                    if (quantidade == null || quantidade <= 0) {
                      return 'Informe a quantidade de parcelas';
                    }
                    return null;
                  },
                ),
              ],
              if (_tipo == 'Despesa' &&
                  _pagamentoTipo == PagamentoTipo.cartaoAlimentacao) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: _foodCardId,
                  decoration: const InputDecoration(
                    labelText: 'Selecionar Vale Alimentacao',
                    border: OutlineInputBorder(),
                  ),
                  items: foodCards
                      .where((f) => f.ativo)
                      .map(
                        (card) => DropdownMenuItem<int>(
                          value: card.id,
                          child: Text(card.nome),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _foodCardId = value;
                    });
                  },
                  validator: (value) {
                    if (value == null) return 'Selecione o vale alimentacao';
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 16),
              if (!_tipoFixo) ...[
                DropdownButtonFormField<String>(
                  key: ValueKey('tipo_$_tipo'),
                  initialValue: _tipo,
                  decoration: const InputDecoration(
                    labelText: 'Tipo',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Despesa', child: Text('Despesa')),
                    DropdownMenuItem(value: 'Receita', child: Text('Receita')),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _tipo = value;
                      _categoriaSelecionada = null;
                    });
                  },
                ),
                const SizedBox(height: 16),
              ],
              DropdownButtonFormField<int>(
                key: ValueKey('cat_$_tipo'),
                initialValue: _categoriaSelecionada,
                decoration: const InputDecoration(
                  labelText: 'Categoria',
                  border: OutlineInputBorder(),
                ),
                items: categoriasFiltradas
                    .map(
                      (categoria) => DropdownMenuItem(
                        value: categoria.id,
                        child: Text(categoria.nome),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _categoriaSelecionada = value;
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return 'Selecione a categoria';
                  }
                  return null;
                },
              ),
              if (categoriasFiltradas.isEmpty) ...[
                const SizedBox(height: 8),
                const Text(
                  'Não há categorias disponíveis para este tipo.',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
              if (_tipo == 'Despesa' && !_isEditing) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isScanning ? null : _mostrarOpcoesEscanear,
                    icon: _isScanning
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('📷', style: TextStyle(fontSize: 18)),
                    label: Text(
                      _isScanning
                          ? 'Processando nota...'
                          : 'Escanear nota fiscal',
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _salvar,
                  child: Text(_isEditing ? 'Atualizar' : 'Salvar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
