import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/credit_card_invoice_model.dart';
import '../../models/credit_card_model.dart';
import '../../viewmodels/credit_card_viewmodel.dart';
import 'nova_fatura_page.dart';
import 'novo_credit_card_page.dart';

class CreditCardsPage extends StatelessWidget {
  const CreditCardsPage({super.key});

  String _moeda(double value) {
    return 'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  String _nomeCartao(CreditCardViewModel vm, int cartaoId) {
    final card = vm.cards.where((c) => c.id == cartaoId).toList();
    return card.isEmpty ? 'Cartao #$cartaoId' : card.first.nome;
  }

  Color _statusColor(CreditCardInvoiceModel invoice) {
    if (invoice.status == CreditCardInvoiceStatus.paga) {
      return Colors.green;
    }
    if (invoice.estaVencida ||
        invoice.status == CreditCardInvoiceStatus.vencida) {
      return Colors.red;
    }
    if (invoice.status == CreditCardInvoiceStatus.parcialmentePaga) {
      return Colors.orange;
    }
    if (invoice.status == CreditCardInvoiceStatus.rolada) {
      return Colors.blueGrey;
    }
    if (invoice.status == CreditCardInvoiceStatus.parcelada) {
      return Colors.deepPurple;
    }
    return Colors.blue;
  }

  Future<void> _confirmarExclusaoCartao(
    BuildContext context,
    CreditCardModel card,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir cartao'),
        content: Text('Deseja excluir ${card.nome}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    await context.read<CreditCardViewModel>().excluirCartao(card.id!);
  }

  Future<void> _confirmarExclusaoFatura(
    BuildContext context,
    CreditCardInvoiceModel invoice,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir fatura'),
        content: Text(
          'Deseja excluir a fatura ${invoice.competencia} '
          'de ${_moeda(invoice.valorTotal)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    await context.read<CreditCardViewModel>().excluirFatura(invoice.id!);
  }

  Future<void> _pagarFatura(
    BuildContext context,
    CreditCardInvoiceModel invoice,
  ) async {
    final valorController = TextEditingController(
      text: invoice.saldoDevedor.toStringAsFixed(2),
    );
    String contaOrigem = 'pix';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pagar fatura'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Saldo devedor: ${_moeda(invoice.saldoDevedor)}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: valorController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9,\.]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Valor do pagamento',
                border: OutlineInputBorder(),
                prefixText: 'R\$ ',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: contaOrigem,
              items: const [
                DropdownMenuItem(value: 'pix', child: Text('Conta PIX')),
                DropdownMenuItem(value: 'debito', child: Text('Conta Debito')),
                DropdownMenuItem(value: 'dinheiro', child: Text('Caixa')),
              ],
              onChanged: (value) {
                if (value != null) contaOrigem = value;
              },
              decoration: const InputDecoration(
                labelText: 'Conta de origem',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      valorController.dispose();
      return;
    }
    if (!context.mounted) {
      valorController.dispose();
      return;
    }

    final valor = double.tryParse(valorController.text.replaceAll(',', '.'));
    valorController.dispose();

    try {
      print('💳 iniciando pagamento da fatura ${invoice.competencia}...');
      print('💰 Valor: R\$ ${valor?.toStringAsFixed(2)}, Conta: $contaOrigem');

      await context.read<CreditCardViewModel>().pagarFatura(
        invoiceId: invoice.id!,
        contaOrigem: contaOrigem,
        valor: valor,
      );

      if (!context.mounted) return;

      print('✅ Pagamento registrado com sucesso!');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Pagamento registrado com sucesso!'),
          duration: Duration(seconds: 2),
        ),
      );

      // Força refresh da página após pagamento
      if (context.mounted) {
        await Future.delayed(const Duration(milliseconds: 500));
        if (context.mounted) {
          context.read<CreditCardViewModel>().carregarDados();
        }
      }
    } on StateError catch (e) {
      if (!context.mounted) return;
      print('❌ StateError ao pagar fatura: ${e.message}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Erro: ${e.message}'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      print('❌ Erro inesperado ao pagar fatura: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Erro inesperado: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _parcelarFatura(
    BuildContext context,
    CreditCardInvoiceModel invoice,
  ) async {
    final parcelasController = TextEditingController(text: '3');
    final jurosController = TextEditingController(text: '2');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Parcelar saldo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Saldo: ${_moeda(invoice.saldoDevedor)}'),
            const SizedBox(height: 12),
            TextFormField(
              controller: parcelasController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Quantidade de parcelas',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: jurosController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9,\.]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Juros mensal (%)',
                border: OutlineInputBorder(),
                helperText: 'Juros simples aplicado ao saldo',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Parcelar'),
          ),
        ],
      ),
    );

    final parcelas = int.tryParse(parcelasController.text) ?? 0;
    final juros =
        double.tryParse(jurosController.text.replaceAll(',', '.')) ?? 0;
    parcelasController.dispose();
    jurosController.dispose();

    if (confirmed != true) return;
    if (!context.mounted) return;

    try {
      await context.read<CreditCardViewModel>().parcelarFatura(
        invoiceId: invoice.id!,
        quantidadeParcelas: parcelas,
        taxaJurosMensal: juros,
      );
    } on StateError catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _mostrarAcoesFatura(
    BuildContext context,
    CreditCardInvoiceModel invoice,
  ) async {
    final acao = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (invoice.podePagar)
              ListTile(
                leading: const Icon(Icons.payments),
                title: const Text('Pagar'),
                onTap: () => Navigator.pop(ctx, 'pagar'),
              ),
            if (invoice.podePagar)
              ListTile(
                leading: const Icon(Icons.credit_score),
                title: const Text('Parcelar saldo'),
                onTap: () => Navigator.pop(ctx, 'parcelar'),
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Excluir fatura'),
              onTap: () => Navigator.pop(ctx, 'excluir'),
            ),
          ],
        ),
      ),
    );

    if (!context.mounted || acao == null) return;

    switch (acao) {
      case 'pagar':
        await _pagarFatura(context, invoice);
      case 'parcelar':
        await _parcelarFatura(context, invoice);
      case 'excluir':
        await _confirmarExclusaoFatura(context, invoice);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cartoes de Credito')),
      body: Consumer<CreditCardViewModel>(
        builder: (context, vm, child) {
          if (vm.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return RefreshIndicator(
            onRefresh: vm.carregarDados,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Cartoes',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (vm.cards.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Nenhum cartao cadastrado.'),
                    ),
                  )
                else
                  ...vm.cards.map((card) {
                    return Card(
                      child: ListTile(
                        title: Text(card.nome),
                        subtitle: Text(
                          '${card.banco} · Limite: ${_moeda(card.limiteTotal)}\n'
                          'Utilizado: ${_moeda(card.limiteUtilizado)} · '
                          'Disponivel: ${_moeda(card.limiteDisponivel)}\n'
                          'Fechamento dia ${card.diaFechamento} · '
                          'Vencimento dia ${card.diaVencimento}',
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'editar') {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      NovoCreditCardPage(card: card),
                                ),
                              );
                            } else if (value == 'excluir') {
                              _confirmarExclusaoCartao(context, card);
                            }
                          },
                          itemBuilder: (ctx) => const [
                            PopupMenuItem(
                              value: 'editar',
                              child: Text('Editar'),
                            ),
                            PopupMenuItem(
                              value: 'excluir',
                              child: Text('Excluir'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Faturas',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const NovaFaturaPage(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Nova'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (vm.invoices.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Nenhuma fatura gerada.'),
                    ),
                  )
                else
                  ...vm.invoices.map((invoice) {
                    final statusColor = _statusColor(invoice);
                    return Card(
                      child: ListTile(
                        title: Text(
                          '${_nomeCartao(vm, invoice.cartaoId)} · ${invoice.competencia}',
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Total: ${_moeda(invoice.valorTotal)}'),
                            if (invoice.valorPago > 0)
                              Text('Pago: ${_moeda(invoice.valorPago)}'),
                            if (invoice.saldoDevedor > 0)
                              Text(
                                'Saldo: ${_moeda(invoice.saldoDevedor)}',
                                style: TextStyle(
                                  color: invoice.estaVencida
                                      ? Colors.red
                                      : null,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            if (invoice.valorRolado > 0)
                              Text('Rolado: ${_moeda(invoice.valorRolado)}'),
                            Text(
                              'Vencimento ${invoice.vencimento} · ${invoice.status.label}',
                              style: TextStyle(color: statusColor),
                            ),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: invoice.podePagar
                            ? FilledButton.tonal(
                                onPressed: () =>
                                    _mostrarAcoesFatura(context, invoice),
                                child: const Text('Acoes'),
                              )
                            : Icon(
                                invoice.status == CreditCardInvoiceStatus.paga
                                    ? Icons.check_circle
                                    : Icons.info_outline,
                                color: statusColor,
                              ),
                        onTap: () => _mostrarAcoesFatura(context, invoice),
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const NovoCreditCardPage()));
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
