import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/credit_card_invoice_model.dart';
import '../../models/credit_card_model.dart';
import '../../viewmodels/credit_card_viewmodel.dart';
import 'novo_credit_card_page.dart';

class CreditCardsPage extends StatelessWidget {
  const CreditCardsPage({super.key});

  String _moeda(double value) {
    return 'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  Future<void> _confirmarExclusao(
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

  Future<void> _pagarFatura(
    BuildContext context,
    CreditCardInvoiceModel invoice,
  ) async {
    String contaOrigem = 'pix';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pagar fatura'),
        content: DropdownButtonFormField<String>(
          initialValue: contaOrigem,
          items: const [
            DropdownMenuItem(value: 'pix', child: Text('Conta PIX')),
            DropdownMenuItem(value: 'debito', child: Text('Conta Debito')),
            DropdownMenuItem(value: 'dinheiro', child: Text('Caixa')),
          ],
          onChanged: (value) {
            if (value != null) {
              contaOrigem = value;
            }
          },
          decoration: const InputDecoration(
            labelText: 'Conta de origem',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Pagar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    await context
        .read<CreditCardViewModel>()
        .pagarFatura(invoiceId: invoice.id!, contaOrigem: contaOrigem);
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
                          'Utilizado: ${_moeda(card.limiteUtilizado)} · Disponivel: ${_moeda(card.limiteDisponivel)}',
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'editar') {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => NovoCreditCardPage(card: card),
                                ),
                              );
                            } else if (value == 'excluir') {
                              _confirmarExclusao(context, card);
                            }
                          },
                          itemBuilder: (ctx) => const [
                            PopupMenuItem(value: 'editar', child: Text('Editar')),
                            PopupMenuItem(value: 'excluir', child: Text('Excluir')),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 20),
                const Text(
                  'Faturas',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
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
                    return Card(
                      child: ListTile(
                        title: Text(
                          'Competencia ${invoice.competencia} · ${_moeda(invoice.valorTotal)}',
                        ),
                        subtitle: Text(
                          'Vencimento ${invoice.vencimento} · Status ${invoice.status.name}',
                        ),
                        trailing: invoice.status == CreditCardInvoiceStatus.paga
                            ? const Icon(Icons.check_circle, color: Colors.green)
                            : FilledButton.tonal(
                                onPressed: () => _pagarFatura(context, invoice),
                                child: const Text('Pagar'),
                              ),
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
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NovoCreditCardPage()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
