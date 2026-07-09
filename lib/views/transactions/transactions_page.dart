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
  bool _fabExpanded = false;

  Color _tipoColor(String tipo) {
    return tipo == 'Receita' ? const Color(0xFF16A34A) : const Color(0xFFDC2626);
  }

  Future<void> _confirmDelete(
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
    if (!mounted) return;

    await context.read<TransacaoViewModel>().excluirTransacao(transacao.id!);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Transação "${transacao.descricao}" excluída.')),
    );
  }

  String _formatarValor(double valor) {
    return 'R\$ ${valor.toStringAsFixed(2)}';
  }

  String _formatarData(String valor) {
    final data = DateTime.tryParse(valor);
    if (data == null) return valor;

    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    return '$dia/$mes/${data.year}';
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

  Widget _buildTransactionsTile(
    BuildContext context,
    CategoriaViewModel categoriaViewModel,
    TransacaoModel transacao,
  ) {
    final categoriaNome = _categoriaNome(categoriaViewModel, transacao.categoriaId);
    final color = _tipoColor(transacao.tipo);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: color.withValues(alpha: 0.16),
              child: Icon(
                transacao.tipo == 'Receita'
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                color: color,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transacao.descricao,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _chipInfo(categoriaNome),
                      _chipInfo(_formatarData(transacao.data)),
                      _chipInfo(_formatarFormaPagamento(transacao.formaPagamento)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _formatarValor(transacao.valor),
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Editar',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => NovaTransacaoPage(transacao: transacao),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      tooltip: 'Excluir',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _confirmDelete(transacao),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chipInfo(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12),
      ),
    );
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

          return Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFFE3F2FD),
                        const Color(0xFFF7FAFF),
                        Colors.white,
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.black.withValues(alpha: 0.08),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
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
                                  key: ValueKey('tf_${transacaoViewModel.tipoFiltro}'),
                                  initialValue: transacaoViewModel.tipoFiltro,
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
                                  key: ValueKey('cf_${transacaoViewModel.tipoFiltro}_${transacaoViewModel.categoriaFiltro}'),
                                  initialValue: transacaoViewModel.categoriaFiltro,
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
                                  key: ValueKey('pf_${transacaoViewModel.periodoFiltro}'),
                                  initialValue: transacaoViewModel.periodoFiltro,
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
                              FilledButton.tonalIcon(
                                onPressed: transacaoViewModel.limparFiltros,
                                icon: const Icon(Icons.filter_alt_off_outlined),
                                label: const Text('Limpar'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: transacoes.isEmpty
                          ? Center(
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.86),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.black.withValues(alpha: 0.08),
                                  ),
                                ),
                                child: const Text(
                                  'Nenhuma transação encontrada.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 16),
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.only(bottom: 96),
                              itemCount: transacoes.length,
                              itemBuilder: (context, index) {
                                return _buildTransactionsTile(
                                  context,
                                  categoriaViewModel,
                                  transacoes[index],
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (_fabExpanded) ...[
            FloatingActionButton.extended(
              heroTag: 'tx_fab_receita',
              onPressed: () {
                setState(() => _fabExpanded = false);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const NovaTransacaoPage(
                      tipoInicial: TipoTransacao.receita,
                    ),
                  ),
                );
              },
              backgroundColor: const Color(0xFF16A34A),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.arrow_upward),
              label: const Text('Receita'),
            ),
            const SizedBox(height: 12),
            FloatingActionButton.extended(
              heroTag: 'tx_fab_gasto',
              onPressed: () {
                setState(() => _fabExpanded = false);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const NovaTransacaoPage(
                      tipoInicial: TipoTransacao.despesa,
                    ),
                  ),
                );
              },
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.arrow_downward),
              label: const Text('Gasto'),
            ),
            const SizedBox(height: 12),
          ],
          FloatingActionButton(
            heroTag: 'tx_fab_main',
            onPressed: () => setState(() => _fabExpanded = !_fabExpanded),
            child: AnimatedRotation(
              turns: _fabExpanded ? 0.125 : 0,
              duration: const Duration(milliseconds: 200),
              child: const Icon(Icons.add),
            ),
          ),
        ],
      ),
    );
  }
}
