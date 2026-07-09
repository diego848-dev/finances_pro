import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/pagamento_tipo.dart';
import '../../models/categoria_model.dart';
import '../../models/parcelamento_model.dart';
import '../../viewmodels/categoria_viewmodel.dart';
import '../../viewmodels/credit_card_viewmodel.dart';
import '../../viewmodels/parcelamento_viewmodel.dart';

class NovoParcelamentoPage extends StatefulWidget {
  const NovoParcelamentoPage({super.key, this.parcelamento});

  final ParcelamentoModel? parcelamento;

  @override
  State<NovoParcelamentoPage> createState() => _NovoParcelamentoPageState();
}

class _NovoParcelamentoPageState extends State<NovoParcelamentoPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _descricaoController = TextEditingController();
  final TextEditingController _valorController = TextEditingController();
  final TextEditingController _quantidadeController = TextEditingController();

  PagamentoTipo _pagamentoTipo = PagamentoTipo.pix;
  String _tipo = 'Despesa';
  int? _categoriaSelecionada;
  int? _cartaoCreditoId;
  bool _ativa = true;
  DateTime? _dataPrimeiraParcela;

  bool get _isEditing => widget.parcelamento != null;

  @override
  void initState() {
    super.initState();

    if (_isEditing) {
      final p = widget.parcelamento!;
      _descricaoController.text = p.descricao;
      _valorController.text = p.valorParcela.toStringAsFixed(2);
      _quantidadeController.text = p.totalParcelas.toString();
      _pagamentoTipo = pagamentoTipoFromDb(_normalizarFormaPagamento(p.formaPagamento));
      _tipo = p.tipo;
      _categoriaSelecionada = p.categoriaId;
      _cartaoCreditoId = p.cartaoCreditoId;
      _ativa = p.ativa;
      _dataPrimeiraParcela = DateTime.tryParse(p.dataPrimeiraParcela);
    }
  }

  @override
  void dispose() {
    _descricaoController.dispose();
    _valorController.dispose();
    _quantidadeController.dispose();
    super.dispose();
  }

  List<CategoriaModel> _categoriasFiltradas(List<CategoriaModel> categorias) {
    return categorias.where((c) => c.tipo == _tipo).toList();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    final categoriaId = _categoriaSelecionada;
    if (categoriaId == null) return;
    if (_dataPrimeiraParcela == null) return;

    final valor = double.tryParse(_valorController.text.replaceAll(',', '.')) ?? 0;
    final quantidade = int.tryParse(_quantidadeController.text) ?? 0;
    final dia = _dataPrimeiraParcela!.day;
    final now = DateTime.now().toIso8601String();
    final dataPrimeira = _toDateOnly(_dataPrimeiraParcela!);

    final parcelamento = ParcelamentoModel(
      id: widget.parcelamento?.id,
      descricao: _descricaoController.text.trim(),
      valorParcela: valor,
      totalParcelas: quantidade,
      parcelaAtual: widget.parcelamento?.parcelaAtual ?? 0,
      categoriaId: categoriaId,
      formaPagamento: _pagamentoTipo.dbValue,
      cartaoCreditoId:
          _pagamentoTipo == PagamentoTipo.credito ? _cartaoCreditoId : null,
      tipo: _tipo,
      dia: dia,
      ativa: _ativa,
      encerrado: widget.parcelamento?.encerrado ?? false,
      dataPrimeiraParcela: dataPrimeira,
      proximaParcela: widget.parcelamento?.proximaParcela ?? dataPrimeira,
      criadoEm: widget.parcelamento?.criadoEm ?? now,
    );

    final viewModel = context.read<ParcelamentoViewModel>();

    if (_isEditing) {
      await viewModel.editarParcelamento(parcelamento);
    } else {
      await viewModel.adicionarParcelamento(parcelamento);
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  String _formatarData(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    return '$dia/$mes/${data.year}';
  }

  String _toDateOnly(DateTime data) {
    final ano = data.year.toString().padLeft(4, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final dia = data.day.toString().padLeft(2, '0');
    return '$ano-$mes-$dia';
  }

  String _normalizarFormaPagamento(String value) {
    final normalized = value.trim().toLowerCase();
    switch (normalized) {
      case 'pix':
        return 'pix';
      case 'credito':
      case 'crédito':
        return 'credito';
      case 'debito':
      case 'débito':
        return 'debito';
      case 'dinheiro':
        return 'dinheiro';
      case 'cartaoalimentacao':
      case 'cartao_alimentacao':
      case 'cartao-alimentacao':
      case 'cartao alimentacao':
      case 'cartaoalimentação':
        return 'cartaoAlimentacao';
      default:
        return 'pix';
    }
  }

  Future<void> _selecionarDataPrimeiraParcela() async {
    final now = DateTime.now();
    final initialDate = _dataPrimeiraParcela ?? DateTime(now.year, now.month + 1, now.day);

    final selecionada = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 15),
    );

    if (selecionada == null) return;

    setState(() {
      _dataPrimeiraParcela = DateTime(
        selecionada.year,
        selecionada.month,
        selecionada.day,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final categorias = context.watch<CategoriaViewModel>().categorias;
    final creditCards = context.watch<CreditCardViewModel>().cards;
    final categoriasFiltradas = _categoriasFiltradas(categorias);

    final dropdownCategoria = categoriasFiltradas.any((c) => c.id == _categoriaSelecionada)
        ? _categoriaSelecionada
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar Parcelamento' : 'Novo Parcelamento'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _descricaoController,
                decoration: const InputDecoration(
                  labelText: 'Descricao',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Informe a descricao';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _valorController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9,\.]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Valor da parcela',
                  border: OutlineInputBorder(),
                  prefixText: 'R\$ ',
                ),
                validator: (value) {
                  final parsed = double.tryParse(value?.replaceAll(',', '.') ?? '');
                  if (parsed == null || parsed <= 0) {
                    return 'Informe um valor positivo';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _quantidadeController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Quantidade de parcelas',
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
              const SizedBox(height: 16),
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
              DropdownButtonFormField<int>(
                key: ValueKey('cat_$_tipo'),
                initialValue: dropdownCategoria,
                decoration: const InputDecoration(
                  labelText: 'Categoria',
                  border: OutlineInputBorder(),
                ),
                items: categoriasFiltradas
                    .map(
                      (categoria) => DropdownMenuItem<int>(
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
              const SizedBox(height: 16),
              DropdownButtonFormField<PagamentoTipo>(
                key: ValueKey('fp_${_pagamentoTipo.dbValue}'),
                initialValue: _pagamentoTipo,
                decoration: const InputDecoration(
                  labelText: 'Meio de pagamento',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: PagamentoTipo.pix, child: Text('Pix')),
                  DropdownMenuItem(value: PagamentoTipo.credito, child: Text('Credito')),
                  DropdownMenuItem(value: PagamentoTipo.debito, child: Text('Debito')),
                  DropdownMenuItem(value: PagamentoTipo.dinheiro, child: Text('Dinheiro')),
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
                  });
                },
              ),
              if (_tipo == 'Despesa' && _pagamentoTipo == PagamentoTipo.credito) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: _cartaoCreditoId,
                  decoration: const InputDecoration(
                    labelText: 'Cartao de Credito',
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
                  onChanged: (value) => setState(() => _cartaoCreditoId = value),
                  validator: (value) => value == null ? 'Selecione o cartao' : null,
                ),
              ],
              const SizedBox(height: 16),
              FormField<DateTime>(
                validator: (_) {
                  if (_dataPrimeiraParcela == null) {
                    return 'Selecione a data da primeira parcela';
                  }
                  return null;
                },
                builder: (state) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _selecionarDataPrimeiraParcela,
                        icon: const Icon(Icons.calendar_today),
                        label: Text(
                          _dataPrimeiraParcela == null
                              ? 'Selecionar data da primeira parcela'
                              : 'Primeira parcela: ${_formatarData(_dataPrimeiraParcela!)}',
                        ),
                      ),
                      if (state.hasError)
                        Padding(
                          padding: const EdgeInsets.only(top: 8, left: 12),
                          child: Text(
                            state.errorText!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('Ativo'),
                  const Spacer(),
                  Switch(
                    value: _ativa,
                    onChanged: (value) {
                      setState(() {
                        _ativa = value;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _salvar,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text(_isEditing ? 'Salvar Alteracoes' : 'Adicionar Parcelamento'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
