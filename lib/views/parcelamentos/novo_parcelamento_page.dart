import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/categoria_model.dart';
import '../../models/parcelamento_model.dart';
import '../../viewmodels/categoria_viewmodel.dart';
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
  final TextEditingController _diaController = TextEditingController();

  String _formaPagamento = 'Pix';
  String _tipo = 'Despesa';
  int? _categoriaSelecionada;
  bool _ativo = true;

  bool get _isEditing => widget.parcelamento != null;

  @override
  void initState() {
    super.initState();

    if (_isEditing) {
      final p = widget.parcelamento!;
      _descricaoController.text = p.descricao;
      _valorController.text = p.valorParcela.toStringAsFixed(2);
      _quantidadeController.text = p.quantidadeParcelas.toString();
      _diaController.text = p.dia.toString();
      _formaPagamento = p.formaPagamento;
      _tipo = p.tipo;
      _categoriaSelecionada = p.categoriaId;
      _ativo = p.ativo;
    }
  }

  @override
  void dispose() {
    _descricaoController.dispose();
    _valorController.dispose();
    _quantidadeController.dispose();
    _diaController.dispose();
    super.dispose();
  }

  List<CategoriaModel> _categoriasFiltradas(List<CategoriaModel> categorias) {
    return categorias.where((c) => c.tipo == _tipo).toList();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    final categoriaId = _categoriaSelecionada;
    if (categoriaId == null) return;

    final valor = double.tryParse(_valorController.text.replaceAll(',', '.')) ?? 0;
    final quantidade = int.tryParse(_quantidadeController.text) ?? 0;
    final dia = int.tryParse(_diaController.text) ?? 0;
    final now = DateTime.now().toIso8601String();

    final parcelamento = ParcelamentoModel(
      id: widget.parcelamento?.id,
      descricao: _descricaoController.text.trim(),
      valorParcela: valor,
      quantidadeParcelas: quantidade,
      parcelaAtual: widget.parcelamento?.parcelaAtual ?? 1,
      categoriaId: categoriaId,
      formaPagamento: _formaPagamento,
      tipo: _tipo,
      dia: dia,
      ativo: _ativo,
      ultimaGeracao: widget.parcelamento?.ultimaGeracao,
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

  @override
  Widget build(BuildContext context) {
    final categorias = context.watch<CategoriaViewModel>().categorias;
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
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
                value: _tipo,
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
                value: dropdownCategoria,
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
              DropdownButtonFormField<String>(
                value: _formaPagamento,
                decoration: const InputDecoration(
                  labelText: 'Forma de pagamento',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'Pix', child: Text('Pix')),
                  DropdownMenuItem(value: 'Dinheiro', child: Text('Dinheiro')),
                  DropdownMenuItem(value: 'Débito', child: Text('Débito')),
                  DropdownMenuItem(value: 'Crédito', child: Text('Crédito')),
                  DropdownMenuItem(value: 'Transferência', child: Text('Transferência')),
                  DropdownMenuItem(value: 'Outro', child: Text('Outro')),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _formaPagamento = value;
                  });
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _diaController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Dia do vencimento',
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
                    value: _ativo,
                    onChanged: (value) {
                      setState(() {
                        _ativo = value;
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
                child: Text(_isEditing ? 'Salvar Alterações' : 'Adicionar Parcelamento'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
