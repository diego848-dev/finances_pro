import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/comunicacao_model.dart';
import '../../models/pending_launch_model.dart';
import '../../viewmodels/categoria_viewmodel.dart';
import '../../viewmodels/comunicacao_viewmodel.dart';
import '../../viewmodels/pending_launch_viewmodel.dart';
import '../../viewmodels/transacao_viewmodel.dart';

class HistoricoComunicacoesPage extends StatefulWidget {
  const HistoricoComunicacoesPage({super.key});

  @override
  State<HistoricoComunicacoesPage> createState() =>
      _HistoricoComunicacoesPageState();
}

class _HistoricoComunicacoesPageState extends State<HistoricoComunicacoesPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ComunicacaoViewModel>().carregarHistorico();
      context.read<PendingLaunchViewModel>().carregarPendencias();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificações'),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
        actions: [
          Consumer<ComunicacaoViewModel>(
            builder: (context, viewModel, child) {
              if (viewModel.historico.isEmpty) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.delete_sweep_rounded),
                tooltip: 'Limpar histórico',
                onPressed: () => _confirmarLimpar(context, viewModel),
              );
            },
          ),
        ],
      ),
      body: Consumer2<PendingLaunchViewModel, ComunicacaoViewModel>(
        builder: (context, pendingViewModel, comunicacaoViewModel, child) {
          final pendencias = pendingViewModel.pendingLaunches;
          final historico = comunicacaoViewModel.historico;

          if (pendencias.isEmpty && historico.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_none_rounded,
                    size: 80,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Nenhuma notificação pendente',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Os avisos adiados e o histórico aparecerão aqui.',
                    style: TextStyle(color: Colors.grey.shade500),
                  ),
                ],
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (pendencias.isNotEmpty) ...[
                _SectionTitle(
                  title: 'Lançamentos pendentes',
                  subtitle: 'Você decide quando lançar cada item.',
                ),
                const SizedBox(height: 12),
                ...pendencias.map(
                  (item) => _PendingLaunchCard(
                    notice: item,
                    isProcessing: pendingViewModel.isProcessing,
                  ),
                ),
                const SizedBox(height: 24),
              ],
              if (historico.isNotEmpty) ...[
                const _SectionTitle(
                  title: 'Histórico',
                  subtitle: 'Comunicações já registradas no aplicativo.',
                ),
                const SizedBox(height: 12),
                ...historico.map(
                  (comunicacao) => _ComunicacaoCard(comunicacao: comunicacao),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  void _confirmarLimpar(BuildContext context, ComunicacaoViewModel viewModel) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Limpar histórico'),
        content: const Text('Tem certeza que deseja limpar todo o histórico?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              viewModel.limparHistorico();
              Navigator.of(ctx).pop();
            },
            child: const Text('Limpar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionTitle({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
        ),
      ],
    );
  }
}

class _PendingLaunchCard extends StatelessWidget {
  final PendingLaunchModel notice;
  final bool isProcessing;

  const _PendingLaunchCard({required this.notice, required this.isProcessing});

  @override
  Widget build(BuildContext context) {
    final color = notice.isRevenue
        ? const Color(0xFF2E7D32)
        : const Color(0xFFC62828);
    final statusLabel = notice.status == PendingLaunchStatus.queued
        ? 'Novo'
        : 'Mais tarde';
    final categoriaNome =
        context.read<CategoriaViewModel>().getById(notice.categoryId)?.nome ??
        'Sem categoria';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  notice.isRevenue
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
                      '${notice.typeLabel} pendente',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notice.displayName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${notice.sourceLabel} em ${_formatarDataLancamento(notice.transactionDate)}',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 4),
          Text(
            'Categoria: $categoriaNome',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          if (notice.deferredAt != null) ...[
            const SizedBox(height: 4),
            Text(
              'Adiado em: ${_formatarDataHora(notice.deferredAt!)}',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            _formatarValor(notice.amount),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: isProcessing
                      ? null
                      : () => _abrirPendencia(context, color, categoriaNome),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Fechar'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: isProcessing
                      ? null
                      : () async {
                          await context
                              .read<PendingLaunchViewModel>()
                              .lancarAviso(
                                notice,
                                context.read<TransacaoViewModel>(),
                              );

                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${notice.displayName} lançado com sucesso.',
                              ),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                  style: FilledButton.styleFrom(
                    backgroundColor: color,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: isProcessing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Lançar'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _abrirPendencia(
    BuildContext context,
    Color color,
    String categoriaNome,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                notice.displayName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text('Categoria: $categoriaNome'),
              Text(
                'Vencimento: ${_formatarDataLancamento(notice.transactionDate)}',
              ),
              Text('Tipo: ${notice.typeLabel}'),
              if (notice.deferredAt != null)
                Text('Adiado em: ${_formatarDataHora(notice.deferredAt!)}'),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Fechar'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        await context
                            .read<PendingLaunchViewModel>()
                            .lancarAviso(
                              notice,
                              context.read<TransacaoViewModel>(),
                            );

                        if (!context.mounted) return;
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '${notice.displayName} lançado com sucesso.',
                            ),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: color,
                          ),
                        );
                      },
                      child: const Text('Lançar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatarValor(double valor) {
    return 'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  String _formatarDataLancamento(String value) {
    final data = DateTime.tryParse(value);
    if (data == null) return value;
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    return '$dia/$mes/${data.year}';
  }

  String _formatarDataHora(DateTime value) {
    final dia = value.day.toString().padLeft(2, '0');
    final mes = value.month.toString().padLeft(2, '0');
    final hora = value.hour.toString().padLeft(2, '0');
    final minuto = value.minute.toString().padLeft(2, '0');
    return '$dia/$mes/${value.year} $hora:$minuto';
  }
}

class _ComunicacaoCard extends StatelessWidget {
  final ComunicacaoModel comunicacao;

  const _ComunicacaoCard({required this.comunicacao});

  @override
  Widget build(BuildContext context) {
    final isNova = comunicacao.isNova;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isNova ? Colors.green.shade50 : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isNova ? Colors.green.shade200 : Colors.grey.shade200,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cabeçalho
            Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: isNova ? Colors.green : Colors.grey,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _formatarData(comunicacao.data),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isNova
                        ? Colors.green.shade700
                        : Colors.grey.shade600,
                  ),
                ),
                const Spacer(),
                if (isNova)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'NOVA',
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.grey.shade400,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Itens agrupados por tipo
            ..._agruparItens(comunicacao.itens),
          ],
        ),
      ),
    );
  }

  List<Widget> _agruparItens(List<ItemComunicacao> itens) {
    final grupos = <String, List<ItemComunicacao>>{};
    for (final item in itens) {
      grupos.putIfAbsent(item.tipo, () => []).add(item);
    }

    final emojis = {
      'Receita': '💰',
      'Despesa': '🧾',
      'Parcela': '📦',
      'Cartão': '💳',
    };

    return grupos.entries.map((entry) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            Text(
              emojis[entry.key] ?? '📌',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                entry.value.map((i) => i.descricao).join(', '),
                style: const TextStyle(fontSize: 13),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  String _formatarData(DateTime data) {
    final agora = DateTime.now();
    final diferenca = agora.difference(data);

    if (diferenca.inDays == 0) return 'Hoje';
    if (diferenca.inDays == 1) return 'Ontem';
    if (diferenca.inDays < 7) return '${diferenca.inDays} dias atrás';

    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    return '$dia/$mes/${data.year}';
  }
}
