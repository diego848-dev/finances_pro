import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/categoria_model.dart';
import '../../models/transacao_model.dart';
import '../../viewmodels/categoria_viewmodel.dart';
import '../../viewmodels/transacao_viewmodel.dart';

class NovaTransacaoPage extends StatefulWidget {
  const NovaTransacaoPage({super.key, this.transacao});

  final TransacaoModel? transacao;

  @override
  State<NovaTransacaoPage> createState() => _NovaTransacaoPageState();
}

class _NovaTransacaoPageState extends State<NovaTransacaoPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _descricaoController = TextEditingController();
  final TextEditingController _valorController = TextEditingController();
  final TextEditingController _dataController = TextEditingController();

  String _tipo = 'Despesa';
  int? _categoriaSelecionada;
  DateTime _dataSelecionada = DateTime.now();

  bool get _isEditing => widget.transacao != null;

  @override
  void initState() {
    super.initState();

    if (_isEditing) {
      final transacao = widget.transacao!;
      _descricaoController.text = transacao.descricao;
      _valorController.text = transacao.valor.toStringAsFixed(2);
      _tipo = transacao.tipo;
      _categoriaSelecionada = transacao.categoriaId;
      _dataSelecionada = DateTime.tryParse(transacao.data) ?? DateTime.now();
    }

    _dataController.text = _formatarData(_dataSelecionada);
  }

  @override
  void dispose() {
    _descricaoController.dispose();
    _valorController.dispose();
    _dataController.dispose();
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

    final valor = double.tryParse(_valorController.text.replaceAll(',', '.')) ?? 0;
    if (valor <= 0) {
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
    );

    if (_isEditing) {
      final viewModel = context.read<TransacaoViewModel>();
      await viewModel.atualizarTransacao(transacao);
    } else {
      final viewModel = context.read<TransacaoViewModel>();
      await viewModel.adicionarTransacao(transacao);
    }

    if (!mounted) return;
    Navigator.of(context).pop();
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
    setState(() {
      _dataSelecionada = data;
      _dataController.text = _formatarData(_dataSelecionada);
    });
  }

  List<CategoriaModel> _categoriasFiltradas(List<CategoriaModel> categorias) {
    final filtradas = categorias.where((categoria) => categoria.tipo == _tipo).toList();
    debugPrint('[DEBUG] Total de categorias: ${categorias.length}');
    debugPrint('[DEBUG] Tipo selecionado: $_tipo');
    debugPrint('[DEBUG] Categorias filtradas: ${filtradas.length}');
    for (var cat in filtradas) {
      debugPrint('  - ${cat.nome} (tipo: ${cat.tipo})');
    }
    return filtradas;
  }

  @override
  Widget build(BuildContext context) {
    final categorias = context.watch<CategoriaViewModel>().categorias;
    final categoriasFiltradas = _categoriasFiltradas(categorias);

    debugPrint('[DEBUG BUILD] Rebuilding NovaTransacaoPage');
    debugPrint('[DEBUG BUILD] Todas as categorias do ViewModel: ${categorias.map((c) => '${c.nome}(${c.tipo})').join(', ')}');

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar Transação' : 'Nova Transação'),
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
                  labelText: 'Valor',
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
                value: _categoriaSelecionada,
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
