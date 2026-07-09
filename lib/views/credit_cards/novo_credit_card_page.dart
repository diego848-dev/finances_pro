import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/credit_card_model.dart';
import '../../viewmodels/credit_card_viewmodel.dart';

class NovoCreditCardPage extends StatefulWidget {
  const NovoCreditCardPage({super.key, this.card});

  final CreditCardModel? card;

  @override
  State<NovoCreditCardPage> createState() => _NovoCreditCardPageState();
}

class _NovoCreditCardPageState extends State<NovoCreditCardPage> {
  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _bancoController = TextEditingController();
  final _bandeiraController = TextEditingController();
  final _corController = TextEditingController(text: '#1976D2');
  final _limiteController = TextEditingController();
  final _diaFechamentoController = TextEditingController();
  final _diaVencimentoController = TextEditingController();
  bool _ativo = true;

  bool get _isEditing => widget.card != null;

  @override
  void initState() {
    super.initState();
    final card = widget.card;
    if (card == null) return;

    _nomeController.text = card.nome;
    _bancoController.text = card.banco;
    _bandeiraController.text = card.bandeira;
    _corController.text = card.cor;
    _limiteController.text = card.limiteTotal.toStringAsFixed(2);
    _diaFechamentoController.text = card.diaFechamento.toString();
    _diaVencimentoController.text = card.diaVencimento.toString();
    _ativo = card.ativo;
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _bancoController.dispose();
    _bandeiraController.dispose();
    _corController.dispose();
    _limiteController.dispose();
    _diaFechamentoController.dispose();
    _diaVencimentoController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    final limite = double.tryParse(_limiteController.text.replaceAll(',', '.')) ?? 0;
    final diaFechamento = int.tryParse(_diaFechamentoController.text) ?? 1;
    final diaVencimento = int.tryParse(_diaVencimentoController.text) ?? 1;

    final card = CreditCardModel(
      id: widget.card?.id,
      nome: _nomeController.text.trim(),
      banco: _bancoController.text.trim(),
      bandeira: _bandeiraController.text.trim(),
      cor: _corController.text.trim(),
      limiteTotal: limite,
      limiteUtilizado: widget.card?.limiteUtilizado ?? 0,
      diaFechamento: diaFechamento,
      diaVencimento: diaVencimento,
      ativo: _ativo,
      dataCriacao: widget.card?.dataCriacao ?? DateTime.now().toIso8601String(),
    );

    final vm = context.read<CreditCardViewModel>();
    if (_isEditing) {
      await vm.atualizarCartao(card);
    } else {
      await vm.adicionarCartao(card);
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar Cartao' : 'Novo Cartao'),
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
                    ? 'Informe o nome do cartao'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bancoController,
                decoration: const InputDecoration(
                  labelText: 'Banco',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Informe o banco'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bandeiraController,
                decoration: const InputDecoration(
                  labelText: 'Bandeira',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Informe a bandeira'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _corController,
                decoration: const InputDecoration(
                  labelText: 'Cor (hex)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Informe a cor'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _limiteController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9,\.]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Limite total',
                  border: OutlineInputBorder(),
                  prefixText: 'R\$ ',
                ),
                validator: (v) {
                  final parsed = double.tryParse(v?.replaceAll(',', '.') ?? '');
                  if (parsed == null || parsed <= 0) {
                    return 'Informe um limite valido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _diaFechamentoController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Dia fechamento',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final parsed = int.tryParse(v ?? '');
                        if (parsed == null || parsed < 1 || parsed > 31) {
                          return 'Dia 1-31';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _diaVencimentoController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Dia vencimento',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final parsed = int.tryParse(v ?? '');
                        if (parsed == null || parsed < 1 || parsed > 31) {
                          return 'Dia 1-31';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Ativo'),
                  const Spacer(),
                  Switch(
                    value: _ativo,
                    onChanged: (value) => setState(() => _ativo = value),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _salvar,
                child: Text(_isEditing ? 'Salvar Alteracoes' : 'Cadastrar Cartao'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
