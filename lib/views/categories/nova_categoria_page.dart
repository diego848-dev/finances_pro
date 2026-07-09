import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/categoria_model.dart';
import '../../viewmodels/categoria_viewmodel.dart';

class NovaCategoriaPage extends StatefulWidget {
  const NovaCategoriaPage({super.key, this.categoria});

  final CategoriaModel? categoria;

  @override
  State<NovaCategoriaPage> createState() => _NovaCategoriaPageState();
}

class _NovaCategoriaPageState extends State<NovaCategoriaPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nomeController = TextEditingController();

  String _tipo = 'Despesa';
  int _icone = Icons.money_off.codePoint;
  int _cor = Colors.red.toARGB32();

  bool get _isEditing => widget.categoria != null;

  @override
  void initState() {
    super.initState();

    if (_isEditing) {
      final categoria = widget.categoria!;
      _nomeController.text = categoria.nome;
      _tipo = categoria.tipo;
      _icone = categoria.icone;
      _cor = categoria.cor;
    }
  }

  @override
  void dispose() {
    _nomeController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final categoria = CategoriaModel(
      id: widget.categoria?.id,
      nome: _nomeController.text.trim(),
      icone: _icone,
      cor: _cor,
      tipo: _tipo,
      isPadrao: widget.categoria?.isPadrao ?? false,
    );

    if (_isEditing) {
      await context.read<CategoriaViewModel>().atualizarCategoria(categoria);
    } else {
      await context.read<CategoriaViewModel>().adicionarCategoria(categoria);
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  void _updateDefaultsForType(String tipo) {
    if (tipo == 'Receita') {
      _icone = Icons.attach_money.codePoint;
      _cor = Colors.green.toARGB32();
    } else {
      _icone = Icons.money_off.codePoint;
      _cor = Colors.red.toARGB32();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar Categoria' : 'Nova Categoria'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nomeController,
                decoration: const InputDecoration(
                  labelText: 'Nome da categoria',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Informe o nome da categoria';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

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
                  if (value != null) {
                    setState(() {
                      _tipo = value;
                      _updateDefaultsForType(value);
                    });
                  }
                },
              ),

              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _salvar,
                  icon: Icon(_isEditing ? Icons.edit : Icons.save),
                  label: Text(_isEditing ? 'Atualizar' : 'Salvar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
