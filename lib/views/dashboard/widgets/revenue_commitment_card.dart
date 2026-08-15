import 'package:flutter/material.dart';

class RevenueCommitmentCard extends StatefulWidget {
  final double receitas;
  final double despesas;
  final double percentual;
  final bool semReceitas;

  const RevenueCommitmentCard({
    super.key,
    required this.receitas,
    required this.despesas,
    required this.percentual,
    required this.semReceitas,
  });

  @override
  State<RevenueCommitmentCard> createState() => _RevenueCommitmentCardState();
}

class _RevenueCommitmentCardState extends State<RevenueCommitmentCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _percentualAnimation;
  late Animation<double> _receitasAnimation;
  late Animation<double> _despesasAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _configureAnimations(
      fromPercentual: 0.0,
      fromReceitas: 0.0,
      fromDespesas: 0.0,
      toPercentual: widget.percentual,
      toReceitas: widget.receitas,
      toDespesas: widget.despesas,
    );
    _controller.forward(from: 0.0);
  }

  @override
  void didUpdateWidget(covariant RevenueCommitmentCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    final changed =
        oldWidget.percentual != widget.percentual ||
        oldWidget.receitas != widget.receitas ||
        oldWidget.despesas != widget.despesas ||
        oldWidget.semReceitas != widget.semReceitas;

    if (!changed) return;

    _configureAnimations(
      fromPercentual: _percentualAnimation.value,
      fromReceitas: _receitasAnimation.value,
      fromDespesas: _despesasAnimation.value,
      toPercentual: widget.percentual,
      toReceitas: widget.receitas,
      toDespesas: widget.despesas,
    );
    _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _configureAnimations({
    required double fromPercentual,
    required double fromReceitas,
    required double fromDespesas,
    required double toPercentual,
    required double toReceitas,
    required double toDespesas,
  }) {
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    _percentualAnimation = Tween<double>(
      begin: fromPercentual,
      end: toPercentual,
    ).animate(curve);

    _receitasAnimation = Tween<double>(
      begin: fromReceitas,
      end: toReceitas,
    ).animate(curve);

    _despesasAnimation = Tween<double>(
      begin: fromDespesas,
      end: toDespesas,
    ).animate(curve);
  }

  String _formatCurrency(double value) {
    final formatted = value.toStringAsFixed(2).replaceAll('.', ',');
    return 'R\$ $formatted';
  }

  Color _mix(Color a, Color b, double t) {
    return Color.lerp(a, b, t.clamp(0.0, 1.0)) ?? a;
  }

  Color _colorForPercent(double percent) {
    const cExcellent = Color(0xFF2E7D32);
    const cVeryGood = Color(0xFF43A047);
    const cAttention = Color(0xFFF9A825);
    const cWarning = Color(0xFFEF6C00);
    const cCritical = Color(0xFFE53935);

    if (percent >= 90) {
      return _mix(cVeryGood, cExcellent, (percent - 90) / 10);
    }
    if (percent >= 70) {
      return _mix(cAttention, cVeryGood, (percent - 70) / 20);
    }
    if (percent >= 50) {
      return _mix(cWarning, cAttention, (percent - 50) / 20);
    }
    if (percent >= 30) {
      return _mix(cCritical, cWarning, (percent - 30) / 20);
    }
    return cCritical;
  }

  String _statusLabel(double percent) {
    if (percent >= 90) return 'Excelente';
    if (percent >= 70) return 'Muito Bom';
    if (percent >= 50) return 'Atenção';
    if (percent >= 30) return 'Alerta';
    return 'Crítico';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final percentual = widget.semReceitas
            ? 0.0
            : _percentualAnimation.value;
        final receitas = _receitasAnimation.value;
        final despesas = _despesasAnimation.value;
        final restante = receitas - despesas;
        final progressColor = _colorForPercent(percentual);
        final progress = widget.semReceitas
            ? 0.0
            : (percentual / 100).clamp(0.0, 1.0);

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: progressColor.withValues(alpha: 0.22)),
            boxShadow: [
              BoxShadow(
                color: progressColor.withValues(alpha: 0.10),
                blurRadius: 14,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.insights_rounded,
                    size: 20,
                    color: Color(0xFF1565C0),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Potencial Financeiro (Receita = 100%)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: progressColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _statusLabel(percentual),
                      style: TextStyle(
                        color: progressColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                widget.semReceitas ? '0%' : '${percentual.round()}%',
                style: TextStyle(
                  fontSize: 36,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  color: progressColor,
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 12,
                  child: Stack(
                    children: [
                      Container(
                        color: const Color(0xFFCFD8DC).withValues(alpha: 0.45),
                      ),
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: progress,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                          decoration: BoxDecoration(
                            color: progressColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (widget.semReceitas)
                const Text(
                  'Sem receitas cadastradas neste mês.',
                  style: TextStyle(
                    color: Color(0xFF616161),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                )
              else ...[
                Text(
                  'Receitas: ${_formatCurrency(receitas)}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF37474F),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Despesas: ${_formatCurrency(despesas)}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF37474F),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Saldo após despesas: ${_formatCurrency(restante)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: restante >= 0
                        ? const Color(0xFF2E7D32)
                        : const Color(0xFFC62828),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
