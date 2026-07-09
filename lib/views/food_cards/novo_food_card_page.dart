import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/food_card_model.dart';
import '../../viewmodels/food_card_viewmodel.dart';

class NovoFoodCardPage extends StatefulWidget {
  const NovoFoodCardPage({super.key, this.card});

  final FoodCardModel? card;

  @override
  State<NovoFoodCardPage> createState() => _NovoFoodCardPageState();
}

class _NovoFoodCardPageState extends State<NovoFoodCardPage> {
  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _operadoraController = TextEditingController();
  final _saldoInicialController = TextEditingController();
  final _saldoAtualController = TextEditingController();
  final _valorRecargaController = TextEditingController();
  final _diaRecargaController = TextEditingController();

  bool _recorrente = false;
  bool _ativo = true;

  bool get _isEditing => widget.card != null;

  @override
  void initState() {
    super.initState();
    final card = widget.card;
    if (card == null) return;

    _nomeController.text = card.nome;
    _operadoraController.text = card.operadora;
    _saldoInicialController.text = card.saldoInicial.toStringAsFixed(2);
    _saldoAtualController.text = card.saldoAtual.toStringAsFixed(2);
    _valorRecargaController.text = card.valorRecarga.toStringAsFixed(2);
    _diaRecargaController.text = card.diaRecarga.toString();
    _recorrente = card.recorrente;
    _ativo = card.ativo;
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _operadoraController.dispose();
    _saldoInicialController.dispose();
    _saldoAtualController.dispose();
    _valorRecargaController.dispose();
    _diaRecargaController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    final saldoInicial =
        double.tryParse(_saldoInicialController.text.replaceAll(',', '.')) ?? 0;
    final saldoAtual =
        double.tryParse(_saldoAtualController.text.replaceAll(',', '.')) ?? 0;
    final valorRecarga =
        double.tryParse(_valorRecargaController.text.replaceAll(',', '.')) ?? 0;
    final diaRecarga = int.tryParse(_diaRecargaController.text) ?? 1;

    final card = FoodCardModel(
      id: widget.card?.id,
      nome: _nomeController.text.trim(),
      operadora: _operadoraController.text.trim(),
      saldoAtual: saldoAtual,
      saldoInicial: saldoInicial,
      valorRecarga: valorRecarga,
      diaRecarga: diaRecarga,
      recorrente: _recorrente,
      ativo: _ativo,
      dataCriacao: widget.card?.dataCriacao ?? DateTime.now().toIso8601String(),
      ultimaRecargaCompetencia: widget.card?.ultimaRecargaCompetencia,
    );

    final vm = context.read<FoodCardViewModel>();
    if (_isEditing) {
      await vm.atualizarCard(card);
    } else {
      await vm.adicionarCard(card);
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar Vale Alimentacao' : 'Novo Vale Alimentacao'),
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
                  labelText: 'Nome',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Informe o nome'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _operadoraController,
                decoration: const InputDecoration(
                  labelText: 'Operadora',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Informe a operadora'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _saldoInicialController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9,\.]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Saldo inicial',
                  border: OutlineInputBorder(),
                  prefixText: 'R\$ ',
                ),
                validator: (v) {
                  final parsed = double.tryParse(v?.replaceAll(',', '.') ?? '');
                  if (parsed == null || parsed < 0) {
                    return 'Saldo inicial invalido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _saldoAtualController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9,\.]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Saldo atual',
                  border: OutlineInputBorder(),
                  prefixText: 'R\$ ',
                ),
                validator: (v) {
                  final parsed = double.tryParse(v?.replaceAll(',', '.') ?? '');
                  if (parsed == null || parsed < 0) {
                    return 'Saldo atual invalido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _valorRecargaController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9,\.]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Valor recarga mensal',
                  border: OutlineInputBorder(),
                  prefixText: 'R\$ ',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _diaRecargaController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Dia da recarga',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final parsed = int.tryParse(v ?? '');
                  if (parsed == null || parsed < 1 || parsed > 31) {
                    return 'Dia deve estar entre 1 e 31';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                value: _recorrente,
                onChanged: (value) => setState(() => _recorrente = value),
                title: const Text('Recarga recorrente mensal'),
              ),
              SwitchListTile(
                value: _ativo,
                onChanged: (value) => setState(() => _ativo = value),
                title: const Text('Ativo'),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _salvar,
                child: Text(_isEditing ? 'Salvar Alteracoes' : 'Cadastrar Vale'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
