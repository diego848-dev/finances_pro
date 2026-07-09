import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/food_card_model.dart';
import '../../viewmodels/food_card_viewmodel.dart';
import 'novo_food_card_page.dart';

class FoodCardsPage extends StatelessWidget {
  const FoodCardsPage({super.key});

  String _moeda(double value) {
    return 'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  Future<void> _confirmarExclusao(
    BuildContext context,
    FoodCardModel card,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir vale alimentacao'),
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

    await context.read<FoodCardViewModel>().excluirCard(card.id!);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vale Alimentacao')),
      body: Consumer<FoodCardViewModel>(
        builder: (context, vm, child) {
          if (vm.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return RefreshIndicator(
            onRefresh: vm.carregarCards,
            child: vm.cards.isEmpty
                ? ListView(
                    children: [
                      SizedBox(height: 120),
                      Center(child: Text('Nenhum vale alimentacao cadastrado.')),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: vm.cards.length,
                    itemBuilder: (context, index) {
                      final card = vm.cards[index];
                      return Card(
                        child: ListTile(
                          title: Text(card.nome),
                          subtitle: Text(
                            '${card.operadora}\nSaldo atual: ${_moeda(card.saldoAtual)}\n'
                            'Recarga: ${_moeda(card.valorRecarga)} no dia ${card.diaRecarga}',
                          ),
                          isThreeLine: true,
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'editar') {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => NovoFoodCardPage(card: card),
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
                    },
                  ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NovoFoodCardPage()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
