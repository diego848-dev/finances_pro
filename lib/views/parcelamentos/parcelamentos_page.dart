import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/parcelamento_model.dart';
import '../../viewmodels/categoria_viewmodel.dart';
import '../../viewmodels/parcelamento_viewmodel.dart';
import 'novo_parcelamento_page.dart';

class ParcelamentosPage extends StatelessWidget {
  const ParcelamentosPage({super.key});

  String _formatarMoeda(double value) {
    return 'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Parcelamentos'),
      ),
      body: SafeArea(
        child: Consumer<ParcelamentoViewModel>(
          builder: (context, viewModel, child) {
            if (viewModel.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 20, 20, 4),
                  child: Text(
                    'Parcelamentos',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Text(
                    'Controle de parcelas mensais',
                    style: TextStyle(fontSize: 14, color: Colors.black54),
                  ),
                ),
                if (viewModel.parcelamentos.isEmpty)
                  const Expanded(
                    child: Center(
                      child: Text('Nenhum parcelamento cadastrado.'),
                    ),
                  )
                else
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () => viewModel.processarParcelamentos(),
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: viewModel.parcelamentos.length,
                        itemBuilder: (context, index) {
                          return _ParcelamentoCard(
                            parcelamento: viewModel.parcelamentos[index],
                            formatarMoeda: _formatarMoeda,
                          );
                        },
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const NovoParcelamentoPage(),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _ParcelamentoCard extends StatelessWidget {
  const _ParcelamentoCard({
    required this.parcelamento,
    required this.formatarMoeda,
  });

  final ParcelamentoModel parcelamento;
  final String Function(double value) formatarMoeda;

  @override
  Widget build(BuildContext context) {
    final categoria = context.watch<CategoriaViewModel>().getById(parcelamento.categoriaId);
    final categoriaNome = categoria?.nome ?? '—';
    final isReceita = parcelamento.tipo == 'Receita';
    final color = isReceita ? const Color(0xFF43A047) : const Color(0xFFE53935);
    final icon = isReceita ? Icons.arrow_upward : Icons.arrow_downward;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: color.withOpacity(0.15),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        parcelamento.descricao,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        categoriaNome,
                        style: const TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Parcela ${parcelamento.parcelaAtual}/${parcelamento.quantidadeParcelas}',
                        style: const TextStyle(fontSize: 12, color: Colors.black45),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Vencimento dia ${parcelamento.dia} · ${parcelamento.formaPagamento}',
                        style: const TextStyle(fontSize: 12, color: Colors.black45),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatarMoeda(parcelamento.valorParcela),
                      style: TextStyle(fontWeight: FontWeight.bold, color: color),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      parcelamento.ativo ? 'Ativo' : 'Inativo',
                      style: TextStyle(
                        color: parcelamento.ativo ? Colors.green : Colors.grey,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Switch(
                      value: parcelamento.ativo,
                      onChanged: (value) {
                        final id = parcelamento.id;
                        if (id == null) return;
                        final vm = context.read<ParcelamentoViewModel>();
                        if (value) {
                          vm.ativar(id);
                        } else {
                          vm.desativar(id);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => NovoParcelamentoPage(parcelamento: parcelamento),
                      ),
                    );
                  },
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Editar'),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () => _confirmarExclusao(context),
                  icon: const Icon(Icons.delete, size: 16, color: Colors.red),
                  label: const Text('Excluir', style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _confirmarExclusao(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir parcelamento'),
        content: Text('Deseja excluir "${parcelamento.descricao}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              final id = parcelamento.id;
              Navigator.of(ctx).pop();
              if (id == null) return;
              context.read<ParcelamentoViewModel>().excluirParcelamento(id);
            },
            child: const Text('Excluir', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
