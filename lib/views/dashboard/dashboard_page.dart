import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/transacao_model.dart';
import '../../viewmodels/dashboard_viewmodel.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  Color _saldoColor(double saldo) {
    if (saldo < 0) return const Color(0xFFEF5350);
    if (saldo < 500) return const Color(0xFFFFCA28);
    return const Color(0xFF66BB6A);
  }

  Color _saldoBackground(double saldo) {
    return _saldoColor(saldo).withOpacity(0.12);
  }

  String _formatCurrency(double value) {
    final formatted = value.toStringAsFixed(2).replaceAll('.', ',');
    return 'R\$ $formatted';
  }

  Widget _buildAnimatedCurrency(
    BuildContext context,
    double value,
    TextStyle style,
  ) {
    final rollingStyle = style.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, child) {
        final text = _formatCurrency(animatedValue);

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(text.length, (index) {
            final char = text[index];

            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, animation) {
                final offsetAnimation = Tween<Offset>(
                  begin: const Offset(0, 1),
                  end: Offset.zero,
                ).animate(animation);

                return ClipRect(
                  child: FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: offsetAnimation,
                      child: child,
                    ),
                  ),
                );
              },
              child: Text(
                char,
                key: ValueKey('$index-$char'),
                style: rollingStyle,
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildTransactionTile(TransacaoModel transacao) {
    final data = DateTime.tryParse(transacao.data);
    final dateText = data != null
        ? '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}'
        : transacao.data;

    final valueText = transacao.valor.toStringAsFixed(2).replaceAll('.', ',');
    final color = transacao.tipo == 'Receita'
        ? const Color(0xFF43A047)
        : const Color(0xFFE53935);

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.15),
          child: Icon(
            transacao.tipo == 'Receita'
                ? Icons.arrow_upward
                : Icons.arrow_downward,
            color: color,
          ),
        ),
        title: Text(transacao.descricao),
        subtitle: Text(dateText),
        trailing: Text(
          'R\$ $valueText',
          style: TextStyle(color: color, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Consumer<DashboardViewModel>(
          builder: (context, viewModel, child) {
            return Stack(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Dashboard',
                        style: TextStyle(
                            fontSize: 28, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Resumo financeiro em tempo real',
                        style: TextStyle(fontSize: 14, color: Colors.black54),
                      ),
                      const SizedBox(height: 24),

                      // SALDO
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: _saldoBackground(viewModel.saldoAtual),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: _saldoColor(viewModel.saldoAtual)
                                .withOpacity(0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Saldo Atual'),
                            const SizedBox(height: 12),
                            _buildAnimatedCurrency(
                              context,
                              viewModel.saldoAtual,
                              TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: _saldoColor(viewModel.saldoAtual),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // CARDS RECEITAS / DESPESAS
                      Row(
                        children: [
                          Expanded(
                            child: _infoCard(
                              'Receitas do mês',
                              viewModel.receitasMes,
                              const Color(0xFF43A047),
                              Icons.trending_up,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _infoCard(
                              'Despesas do mês',
                              viewModel.despesasMes,
                              const Color(0xFFE53935),
                              Icons.trending_down,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      _infoCard(
                        'Saldo previsto',
                        viewModel.saldoPrevisto,
                        const Color(0xFF1E88E5),
                        Icons.show_chart,
                      ),

                      const SizedBox(height: 24),

                      // ÚLTIMOS LANÇAMENTOS
                      const Text(
                        'Últimos lançamentos',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),

                      if (viewModel.ultimosLancamentos.isEmpty)
                        const Text('Nenhuma transação recente.')
                      else
                        Column(
                          children: viewModel.ultimosLancamentos
                              .map(_buildTransactionTile)
                              .toList(),
                        ),

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
                if (viewModel.isLoading)
                  const Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: LinearProgressIndicator(minHeight: 3),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _infoCard(
    String title,
    double value,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(title),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _formatCurrency(value),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
