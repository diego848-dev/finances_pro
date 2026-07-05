import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/categoria_model.dart';
import '../../models/transacao_model.dart';
import '../../viewmodels/categoria_viewmodel.dart';
import '../../viewmodels/transacao_viewmodel.dart';
import 'nova_transacao_page.dart';

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  Future<void> _confirmDelete(
    BuildContext context,
    TransacaoModel transacao,
  ) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Confirmar exclusão'),
          content: const Text('Tem certeza que deseja excluir esta transação?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (confirmado != true) return;

    await context.read<TransacaoViewModel>().excluirTransacao(transacao.id!);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Transação "${transacao.descricao}" excluída.')),
    );
  }

  String _formatarValor(double valor) {
    return 'R\$ ${valor.toStringAsFixed(2)}';
  }

  String _categoriaNome(
    CategoriaViewModel categoriaViewModel,
    int categoriaId,
  ) {
    final categoria = categoriaViewModel.getById(categoriaId);
    return categoria?.nome ?? 'Categoria removida';
  }

  List<CategoriaModel> _categoriasFiltradas(
    CategoriaViewModel categoriaViewModel,
    String tipoFiltro,
  ) {
    final categorias = categoriaViewModel.categorias;
    if (tipoFiltro == 'Todos') {
      return categorias;
    }
    return categorias.where((categoria) => categoria.tipo == tipoFiltro).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lançamentos'),
      ),
      body: Consumer2<CategoriaViewModel, TransacaoViewModel>(
        builder: (context, categoriaViewModel, transacaoViewModel, child) {
          if (transacaoViewModel.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final transacoes = transacaoViewModel.transacoes;
          final categoriasFiltro = _categoriasFiltradas(
            categoriaViewModel,
            transacaoViewModel.tipoFiltro,
          );

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Pesquisar descrição',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: transacaoViewModel.atualizarPesquisa,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: transacaoViewModel.tipoFiltro,
                        decoration: const InputDecoration(
                          labelText: 'Tipo',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Todos', child: Text('Todos')),
                          DropdownMenuItem(value: 'Receita', child: Text('Receita')),
                          DropdownMenuItem(value: 'Despesa', child: Text('Despesa')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            transacaoViewModel.atualizarTipoFiltro(value);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<int?>(
                        value: transacaoViewModel.categoriaFiltro,
                        decoration: const InputDecoration(
                          labelText: 'Categoria',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('Todas')),
                          ...categoriasFiltro.map(
                            (categoria) => DropdownMenuItem(
                              value: categoria.id,
                              child: Text(categoria.nome),
                            ),
                          ),
                        ],
                        onChanged: transacaoViewModel.atualizarCategoriaFiltro,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<PeriodoFiltro>(
                        value: transacaoViewModel.periodoFiltro,
                        decoration: const InputDecoration(
                          labelText: 'Período',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(value: PeriodoFiltro.todos, child: Text('Todos')),
                          DropdownMenuItem(value: PeriodoFiltro.seteDias, child: Text('Últimos 7 dias')),
                          DropdownMenuItem(value: PeriodoFiltro.quinzeDias, child: Text('Últimos 15 dias')),
                          DropdownMenuItem(value: PeriodoFiltro.trintaDias, child: Text('Último mês')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            transacaoViewModel.atualizarPeriodoFiltro(value);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: transacaoViewModel.limparFiltros,
                      child: const Text('Limpar'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: transacoes.isEmpty
                      ? const Center(
                          child: Text(
                            'Nenhuma transação encontrada.',
                            style: TextStyle(fontSize: 16),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 96),
                          itemCount: transacoes.length,
                          itemBuilder: (context, index) {
                            final transacao = transacoes[index];
                            final categoriaNome = _categoriaNome(
                              categoriaViewModel,
                              transacao.categoriaId,
                            );

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: transacao.tipo == 'Receita'
                                      ? Colors.green
                                      : Colors.red,
                                  child: Icon(
                                    transacao.tipo == 'Receita'
                                        ? Icons.arrow_upward
                                        : Icons.arrow_downward,
                                    color: Colors.white,
                                  ),
                                ),
                                title: Text(transacao.descricao),
                                subtitle: Text('$categoriaNome • ${transacao.data}'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _formatarValor(transacao.valor),
                                      style: TextStyle(
                                        color: transacao.tipo == 'Receita'
                                            ? Colors.green.shade700
                                            : Colors.red.shade700,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => NovaTransacaoPage(
                                              transacao: transacao,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete),
                                      onPressed: () => _confirmDelete(context, transacao),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const NovaTransacaoPage(),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
