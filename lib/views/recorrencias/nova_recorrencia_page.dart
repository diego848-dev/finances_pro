import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/pagamento_tipo.dart';
import '../../models/categoria_model.dart';
import '../../models/recorrencia_model.dart';
import '../../viewmodels/categoria_viewmodel.dart';
import '../../viewmodels/credit_card_viewmodel.dart';
import '../../viewmodels/food_card_viewmodel.dart';
import '../../viewmodels/recorrencia_viewmodel.dart';

class NovaRecorrenciaPage extends StatefulWidget {
  const NovaRecorrenciaPage({super.key, this.recorrencia});

  final RecorrenciaModel? recorrencia;

  @override
  State<NovaRecorrenciaPage> createState() => _NovaRecorrenciaPageState();
}

class _NovaRecorrenciaPageState extends State<NovaRecorrenciaPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _descricaoController = TextEditingController();
  final TextEditingController _valorController = TextEditingController();
  final TextEditingController _diaController = TextEditingController();

  String _tipo = 'Despesa';
  PagamentoTipo _pagamentoTipo = PagamentoTipo.pix;
  int? _categoriaSelecionada;
  int? _cartaoCreditoId;
  int? _foodCardId;
  bool _ativa = true;

  bool get _isEditing => widget.recorrencia != null;

  @override
  void initState() {
    super.initState();

    if (_isEditing) {
      final r = widget.recorrencia!;
      _descricaoController.text = r.descricao;
      _valorController.text = r.valor.toStringAsFixed(2);
      _diaController.text = r.dia.toString();
      _tipo = r.tipo;
      _pagamentoTipo = pagamentoTipoFromDb(r.formaPagamento);
      _categoriaSelecionada = r.categoriaId;
      _cartaoCreditoId = r.cartaoCreditoId;
      _foodCardId = r.foodCardId;
      _ativa = r.ativa;
    }
  }

  @override
  void dispose() {
    _descricaoController.dispose();
    _valorController.dispose();
    _diaController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    final categoriaId = _categoriaSelecionada;
    if (categoriaId == null) return;

    final valor =
        double.tryParse(_valorController.text.replaceAll(',', '.')) ?? 0;
    final dia = int.tryParse(_diaController.text) ?? 0;
    final now = DateTime.now().toIso8601String();

    final recorrencia = RecorrenciaModel(
      id: widget.recorrencia?.id,
      descricao: _descricaoController.text.trim(),
      valor: valor,
      categoriaId: categoriaId,
      tipo: _tipo,
        formaPagamento: _pagamentoTipo.dbValue,
        cartaoCreditoId: _pagamentoTipo == PagamentoTipo.credito ? _cartaoCreditoId : null,
        foodCardId:
          _pagamentoTipo == PagamentoTipo.cartaoAlimentacao ? _foodCardId : null,
      dia: dia,
      ativa: _ativa,
      dataPrimeiraExecucao: widget.recorrencia?.dataPrimeiraExecucao ?? '',
      proximaExecucao: widget.recorrencia?.proximaExecucao ?? '',
      criadoEm: widget.recorrencia?.criadoEm ?? now,
    );

    final viewModel = context.read<RecorrenciaViewModel>();

    if (_isEditing) {
      await viewModel.editarRecorrencia(recorrencia);
    } else {
      await viewModel.adicionarRecorrencia(recorrencia);
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  List<CategoriaModel> _categoriasFiltradas(List<CategoriaModel> categorias) {
    return categorias.where((c) => c.tipo == _tipo).toList();
  }

  @override
  Widget build(BuildContext context) {
    final categorias = context.watch<CategoriaViewModel>().categorias;
    final creditCards = context.watch<CreditCardViewModel>().cards;
    final foodCards = context.watch<FoodCardViewModel>().cards;
    final categoriasFiltradas = _categoriasFiltradas(categorias);

    final dropdownValue = categoriasFiltradas.any((c) => c.id == _categoriaSelecionada)
        ? _categoriaSelecionada
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar Recorrência' : 'Nova Recorrência'),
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
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9,\.]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Valor',
                  border: OutlineInputBorder(),
                  prefixText: 'R\$ ',
                ),
                validator: (value) {
                  final parsed =
                      double.tryParse(value?.replaceAll(',', '.') ?? '');
                  if (parsed == null || parsed <= 0) {
                    return 'Informe um valor positivo';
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
                  initialValue: dropdownValue,
                decoration: const InputDecoration(
                  labelText: 'Categoria',
                  border: OutlineInputBorder(),
                ),
                items: categoriasFiltradas.map((categoria) {
                  return DropdownMenuItem<int>(
                    value: categoria.id,
                    child: Text(categoria.nome),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _categoriaSelecionada = value;
                  });
                },
                validator: (value) {
                  if (value == null) return 'Selecione uma categoria';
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
                    _foodCardId = null;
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
              if (_tipo == 'Despesa' &&
                  _pagamentoTipo == PagamentoTipo.cartaoAlimentacao) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: _foodCardId,
                  decoration: const InputDecoration(
                    labelText: 'Vale Alimentacao',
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
                  onChanged: (value) => setState(() => _foodCardId = value),
                  validator: (value) => value == null ? 'Selecione o vale' : null,
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _diaController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Dia do mês',
                  border: OutlineInputBorder(),
                  hintText: '1 a 31',
                ),
                validator: (value) {
                  final dia = int.tryParse(value ?? '');
                  if (dia == null || dia < 1 || dia > 31) {
                    return 'Informe um dia entre 1 e 31';
                  }
                  return null;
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
                child: Text(
                  _isEditing ? 'Salvar Alterações' : 'Adicionar Recorrência',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
