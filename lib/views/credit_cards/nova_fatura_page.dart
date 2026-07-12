import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/credit_card_model.dart';
import '../../viewmodels/credit_card_viewmodel.dart';

class NovaFaturaPage extends StatefulWidget {
  const NovaFaturaPage({super.key});

  @override
  State<NovaFaturaPage> createState() => _NovaFaturaPageState();
}

class _NovaFaturaPageState extends State<NovaFaturaPage> {
  final _formKey = GlobalKey<FormState>();
  final _valorController = TextEditingController();

  int? _cartaoId;
  DateTime _competencia = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _vencimento = DateTime.now().add(const Duration(days: 10));

  String _competenciaLabel() {
    final ano = _competencia.year.toString().padLeft(4, '0');
    final mes = _competencia.month.toString().padLeft(2, '0');
    return '$ano-$mes';
  }

  Future<void> _selecionarCompetencia() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _competencia,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Competencia da fatura',
    );
    if (picked == null) return;
    setState(() {
      _competencia = DateTime(picked.year, picked.month);
    });
  }

  Future<void> _selecionarVencimento() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _vencimento,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Vencimento da fatura',
    );
    if (picked == null) return;
    setState(() => _vencimento = picked);
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_cartaoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione um cartao')),
      );
      return;
    }

    final valor = double.tryParse(_valorController.text.replaceAll(',', '.')) ?? 0;

    try {
      await context.read<CreditCardViewModel>().criarFatura(
            cartaoId: _cartaoId!,
            competencia: _competenciaLabel(),
            vencimento: _vencimento,
            valorInicial: valor,
          );
    } on StateError catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _valorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cards = context.watch<CreditCardViewModel>().cards;

    return Scaffold(
      appBar: AppBar(title: const Text('Nova Fatura')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              DropdownButtonFormField<int>(
                initialValue: _cartaoId,
                decoration: const InputDecoration(
                  labelText: 'Cartao',
                  border: OutlineInputBorder(),
                ),
                items: cards
                    .map(
                      (CreditCardModel card) => DropdownMenuItem<int>(
                        value: card.id,
                        child: Text('${card.nome} (${card.banco})'),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _cartaoId = value),
                validator: (value) => value == null ? 'Selecione um cartao' : null,
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Competencia'),
                subtitle: Text(_competenciaLabel()),
                trailing: const Icon(Icons.calendar_month),
                onTap: _selecionarCompetencia,
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Vencimento'),
                subtitle: Text(
                  '${_vencimento.day.toString().padLeft(2, '0')}/'
                  '${_vencimento.month.toString().padLeft(2, '0')}/'
                  '${_vencimento.year}',
                ),
                trailing: const Icon(Icons.event),
                onTap: _selecionarVencimento,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _valorController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9,\.]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Valor inicial (opcional)',
                  border: OutlineInputBorder(),
                  prefixText: 'R\$ ',
                  helperText: 'Compras no cartao somam automaticamente nesta fatura',
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _salvar,
                child: const Text('Criar Fatura'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
