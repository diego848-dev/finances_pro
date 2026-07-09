import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/recorrencia_model.dart';
import '../../viewmodels/categoria_viewmodel.dart';
import '../../viewmodels/recorrencia_viewmodel.dart';
import '../parcelamentos/parcelamentos_page.dart';
import 'nova_recorrencia_page.dart';

class RecorrenciasPage extends StatelessWidget {
  const RecorrenciasPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Consumer<RecorrenciaViewModel>(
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
                    'Recorrências',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Text(
                    'Lançamentos recorrentes',
                    style: TextStyle(fontSize: 14, color: Colors.black54),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ParcelamentosPage(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.credit_card),
                    label: const Text('Abrir Parcelamentos'),
                  ),
                ),
                if (viewModel.recorrencias.isEmpty)
                  const Expanded(
                    child: Center(
                      child: Text('Nenhuma recorrência cadastrada.'),
                    ),
                  )
                else
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () => viewModel.processarRecorrencias(),
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: viewModel.recorrencias.length,
                        itemBuilder: (context, index) {
                          return _RecorrenciaCard(
                            recorrencia: viewModel.recorrencias[index],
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
              builder: (_) => const NovaRecorrenciaPage(),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _RecorrenciaCard extends StatelessWidget {
  const _RecorrenciaCard({required this.recorrencia});

  final RecorrenciaModel recorrencia;

  String _formatarData(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return '--/--/----';
    final dia = parsed.day.toString().padLeft(2, '0');
    final mes = parsed.month.toString().padLeft(2, '0');
    return '$dia/$mes/${parsed.year}';
  }

  String _formatarFormaPagamento(String value) {
    switch (value.trim().toLowerCase()) {
      case 'pix':
        return 'Pix';
      case 'credito':
        return 'Crédito';
      case 'debito':
        return 'Débito';
      case 'dinheiro':
        return 'Dinheiro';
      case 'cartaoalimentacao':
      case 'cartao_alimentacao':
      case 'cartao-alimentacao':
      case 'cartao alimentacao':
      case 'cartaoalimentação':
        return 'Cartao Alimentacao';
      default:
        return value;
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriaVM = context.watch<CategoriaViewModel>();
    final categoria = categoriaVM.getById(recorrencia.categoriaId);
    final categoriaNome = categoria?.nome ?? '—';

    final isReceita = recorrencia.tipo == 'Receita';
    final color =
        isReceita ? const Color(0xFF43A047) : const Color(0xFFE53935);
    final icon = isReceita ? Icons.arrow_upward : Icons.arrow_downward;
    final valorFormatado =
        'R\$ ${recorrencia.valor.toStringAsFixed(2).replaceAll('.', ',')}';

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
                  backgroundColor: color.withValues(alpha: 0.15),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recorrencia.descricao,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        categoriaNome,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Próxima: ${_formatarData(recorrencia.proximaExecucao)} · ${recorrencia.tipo} · ${_formatarFormaPagamento(recorrencia.formaPagamento)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black45,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      valorFormatado,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    Switch(
                      value: recorrencia.ativa,
                      onChanged: (value) {
                        final id = recorrencia.id;
                        if (id == null) return;
                        final vm = context.read<RecorrenciaViewModel>();
                        if (value) {
                          vm.ativarRecorrencia(id);
                        } else {
                          vm.desativarRecorrencia(id);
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
                        builder: (_) =>
                            NovaRecorrenciaPage(recorrencia: recorrencia),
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
                  label: const Text(
                    'Excluir',
                    style: TextStyle(color: Colors.red),
                  ),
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
        title: const Text('Excluir recorrência'),
        content: Text('Deseja excluir "${recorrencia.descricao}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              final id = recorrencia.id;
              Navigator.of(ctx).pop();
              if (id == null) return;
              context.read<RecorrenciaViewModel>().excluirRecorrencia(id);
            },
            child: const Text(
              'Excluir',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}
