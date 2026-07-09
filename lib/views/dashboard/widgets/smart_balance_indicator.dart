// lib/views/dashboard/widgets/smart_balance_indicator.dart

import 'package:flutter/material.dart';
import '../../../viewmodels/dashboard_viewmodel.dart';

class SmartBalanceIndicator extends StatelessWidget {
  final DashboardViewModel viewModel;

  const SmartBalanceIndicator({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    // Usa a receita do mês como base (salário)
    final salario = viewModel.receitasMes;

    // Se não tiver receitas no mês, mostra mensagem sem botão
    if (salario <= 0) {
      return _buildSemReceitaCard();
    }

    // Calcula o saldo disponível (dinheiro + vale - fatura do cartão)
    final saldoDisponivel =
        viewModel.saldoAtual +
        viewModel.saldoValeAlimentacao -
        viewModel.proximaFaturaValor;

    // Calcula o percentual em relação à receita do mês
    final porcentagem = (saldoDisponivel / salario).clamp(0.0, 1.0);

    // Largura disponível para a barra
    final screenWidth = MediaQuery.of(context).size.width;
    final barWidth = screenWidth - 80;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_getCorFundo(porcentagem), Colors.white.withOpacity(0.3)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _getCor(porcentagem).withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Título
          Row(
            children: [
              const Icon(Icons.show_chart, color: Colors.white, size: 24),
              const SizedBox(width: 12),
              const Text(
                'Seu Potencial Financeiro',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${(porcentagem * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Barra de progresso personalizada
          _buildProgressBar(porcentagem, barWidth, context),

          const SizedBox(height: 16),

          // Valores detalhados
          Row(
            children: [
              _buildInfoItem(
                '💰 Saldo',
                _formatCurrency(viewModel.saldoAtual),
                Colors.green,
              ),
              const SizedBox(width: 8),
              _buildInfoItem(
                '💳 Fatura',
                _formatCurrency(viewModel.proximaFaturaValor),
                Colors.red,
              ),
              const SizedBox(width: 8),
              _buildInfoItem(
                '🍽️ Vale',
                _formatCurrency(viewModel.saldoValeAlimentacao),
                Colors.orange,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Saldo disponível vs Receita do mês
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Saldo Disponível',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        _formatCurrency(saldoDisponivel),
                        style: TextStyle(
                          color: _getCor(porcentagem),
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Receitas do Mês',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        _formatCurrency(salario),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Status
          Text(
            _getStatusMessage(porcentagem, saldoDisponivel),
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSemReceitaCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.grey[700]!, Colors.grey[500]!],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.white, size: 24),
              const SizedBox(width: 12),
              const Text(
                'Sem Receitas no Mês',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Adicione receitas (como salário) para acompanhar seu potencial financeiro.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar(
    double porcentagem,
    double barWidth,
    BuildContext context,
  ) {
    final cor = _getCor(porcentagem);

    return Column(
      children: [
        SizedBox(
          height: 20,
          width: barWidth,
          child: Stack(
            children: [
              // Fundo da barra
              Container(
                width: barWidth,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),

              // Barra de progresso
              if (porcentagem > 0)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: barWidth * porcentagem,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.green,
                          Colors.yellow,
                          Colors.orange,
                          Colors.red,
                        ],
                        stops: const [0.0, 0.3, 0.6, 0.9],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

              // Marcador (ceta)
              Positioned(
                left: (barWidth * porcentagem) - 10,
                top: -12,
                child: Icon(Icons.arrow_drop_up, color: cor, size: 36),
              ),

              // Texto do percentual centralizado
              Center(
                child: Text(
                  '${(porcentagem * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                    color: porcentagem > 0.5 ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),

        // Marcadores de referência
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildMarker('0%', Colors.red.withOpacity(0.5)),
            _buildMarker('25%', Colors.orange.withOpacity(0.5)),
            _buildMarker('50%', Colors.yellow.withOpacity(0.5)),
            _buildMarker('75%', Colors.lightGreen.withOpacity(0.5)),
            _buildMarker('100%', Colors.green.withOpacity(0.5)),
          ],
        ),
      ],
    );
  }

  Widget _buildMarker(String label, Color color) {
    return Column(
      children: [
        Container(width: 2, height: 6, color: color),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 8),
        ),
      ],
    );
  }

  Widget _buildInfoItem(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 9,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 10,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Color _getCor(double porcentagem) {
    if (porcentagem >= 0.8) return Colors.green;
    if (porcentagem >= 0.6) return Colors.lightGreen;
    if (porcentagem >= 0.4) return Colors.orange;
    if (porcentagem >= 0.2) return Colors.orange[700]!;
    return Colors.red;
  }

  Color _getCorFundo(double porcentagem) {
    if (porcentagem >= 0.8) return Colors.green[700]!;
    if (porcentagem >= 0.6) return Colors.lightGreen[700]!;
    if (porcentagem >= 0.4) return Colors.orange[700]!;
    if (porcentagem >= 0.2) return Colors.orange[900]!;
    return Colors.red[900]!;
  }

  String _getStatusMessage(double porcentagem, double saldoDisponivel) {
    if (porcentagem >= 0.8) {
      return '🟢 Excelente! Você tem ${(porcentagem * 100).toStringAsFixed(0)}% da sua receita disponível.';
    } else if (porcentagem >= 0.6) {
      return '🟢 Bom! Você tem ${(porcentagem * 100).toStringAsFixed(0)}% da sua receita disponível.';
    } else if (porcentagem >= 0.4) {
      return '🟡 Atenção! Você tem ${(porcentagem * 100).toStringAsFixed(0)}% da receita disponível. Cuidado com os gastos.';
    } else if (porcentagem >= 0.2) {
      return '🟠 Cuidado! Você já gastou mais de ${((1 - porcentagem) * 100).toStringAsFixed(0)}% da sua receita.';
    } else {
      return '🔴 Crítico! Você já gastou quase toda sua receita. Revise seus gastos urgentemente.';
    }
  }

  String _formatCurrency(double value) {
    final formatted = value.toStringAsFixed(2).replaceAll('.', ',');
    return 'R\$ $formatted';
  }
}
