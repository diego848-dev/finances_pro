// lib/views/dashboard/widgets/smart_balance_indicator.dart

import 'package:flutter/material.dart';
import 'dart:async';
import '../../../viewmodels/dashboard_viewmodel.dart';

enum FinancialColorLevel { healthy, balanced, attention, warning, critical }

class FinancialColorPalette {
  final Color primary;
  final Color secondary;
  final Color accent;
  final Color textColor;
  final Color shadowColor;
  final Color borderColor;
  final Color progressColor;
  final String emoji;
  final String statusMessage;
  final bool hasAnimation;

  const FinancialColorPalette({
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.textColor,
    required this.shadowColor,
    required this.borderColor,
    required this.progressColor,
    required this.emoji,
    required this.statusMessage,
    this.hasAnimation = false,
  });
}

class SmartBalanceIndicator extends StatefulWidget {
  final DashboardViewModel viewModel;

  const SmartBalanceIndicator({super.key, required this.viewModel});

  @override
  State<SmartBalanceIndicator> createState() => _SmartBalanceIndicatorState();
}

class _SmartBalanceIndicatorState extends State<SmartBalanceIndicator>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late AnimationController _balanceChangeController;
  late AnimationController _measurementController;
  late AnimationController _gradientController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scoreAnimation;
  late Animation<double> _powerAnimation;
  late PageController _pageController;
  Timer? _carouselTimer;

  int _previousScore = 0;
  double _previousBalance = 0.0;
  int _currentMessageIndex = 0;
  FinancialColorLevel _currentLevel = FinancialColorLevel.healthy;

  double get _poderFinanceiro {
    return widget.viewModel.saldoDisponivel +
        widget.viewModel.saldoValeAlimentacao;
  }

  @override
  void initState() {
    super.initState();
    _previousScore = widget.viewModel.financialScore;
    _previousBalance = _poderFinanceiro;

    _balanceChangeController = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );

    _measurementController = AnimationController(
      duration: const Duration(milliseconds: 1100),
      vsync: this,
    );

    _gradientController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    );

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _pageController = PageController(viewportFraction: 0.85);

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.3, 1.0, curve: Curves.easeOut),
      ),
    );

    _configureMeasurementAnimations(
      widget.viewModel.financialScore,
      _poderFinanceiro,
    );
    _measurementController.forward(from: 0.0);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startCarousel();
    });
  }

  @override
  void didUpdateWidget(SmartBalanceIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);

    final novoScore = widget.viewModel.financialScore;
    final novoSaldo = _poderFinanceiro;

    if (_previousScore != novoScore) {
      _animationController.forward(from: 0.0);
      _configureMeasurementAnimations(novoScore, novoSaldo);
      _measurementController.forward(from: 0.0);
      _previousScore = novoScore;
      _startCarousel();
    }

    if (_previousBalance != novoSaldo) {
      _balanceChangeController.forward(from: 0.0);
      _configureMeasurementAnimations(novoScore, novoSaldo);
      _measurementController.forward(from: 0.0);
      _previousBalance = novoSaldo;

      final level = _getFinancialLevel(novoSaldo);
      if (level == FinancialColorLevel.critical) {
        _gradientController.repeat();
      } else {
        _gradientController.stop();
        _gradientController.reset();
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _balanceChangeController.dispose();
    _measurementController.dispose();
    _gradientController.dispose();
    _pageController.dispose();
    _carouselTimer?.cancel();
    super.dispose();
  }

  void _configureMeasurementAnimations(int score, double poderFinanceiro) {
    final boundedScore = score.clamp(0, 100).toDouble();
    final easing = CurvedAnimation(
      parent: _measurementController,
      curve: Curves.easeOutCubic,
    );

    _scoreAnimation = Tween<double>(
      begin: 0,
      end: boundedScore,
    ).animate(easing);
    _powerAnimation = Tween<double>(
      begin: 0,
      end: poderFinanceiro,
    ).animate(easing);
  }

  void _startCarousel() {
    _carouselTimer?.cancel();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pageController.hasClients) {
        _carouselTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
          if (mounted && _pageController.hasClients) {
            final nextIndex =
                (_currentMessageIndex + 1) % _getMessages().length;
            _pageController.animateToPage(
              nextIndex,
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeInOut,
            );
            setState(() {
              _currentMessageIndex = nextIndex;
            });
          }
        });
      }
    });
  }

  FinancialColorLevel _getFinancialLevel(double saldo) {
    if (saldo > 500) return FinancialColorLevel.healthy;
    if (saldo >= 0) return FinancialColorLevel.balanced;
    if (saldo >= -500) return FinancialColorLevel.attention;
    if (saldo >= -3000) return FinancialColorLevel.warning;
    return FinancialColorLevel.critical;
  }

  @override
  Widget build(BuildContext context) {
    final saldo = widget.viewModel.saldoDisponivel;
    final valeAlimentacao = widget.viewModel.saldoValeAlimentacao;
    final poderFinanceiro = _poderFinanceiro;

    final level = _getFinancialLevel(poderFinanceiro);

    if (_currentLevel != level) {
      _currentLevel = level;
    }

    return AnimatedBuilder(
      animation: Listenable.merge([
        _balanceChangeController,
        _measurementController,
      ]),
      builder: (context, child) {
        final animatedScore = _scoreAnimation.value.round().clamp(0, 100);
        final animatedPoderFinanceiro = _powerAnimation.value;

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, Color(0xFFFAFAFA)],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.shade200,
                blurRadius: 15,
                offset: const Offset(0, 6),
              ),
            ],
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Título e Score
              Row(
                children: [
                  const Text('📊', style: TextStyle(fontSize: 22)),
                  const SizedBox(width: 10),
                  Text(
                    'Potencial Financeiro',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const Spacer(),
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$animatedScore',
                              style: TextStyle(
                                color: Colors.grey.shade800,
                                fontWeight: FontWeight.bold,
                                fontSize: 22,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '/100',
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontWeight: FontWeight.w500,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Poder Financeiro
              Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.savings,
                            color: Color(0xFFFF8F00),
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Poder Financeiro',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Saldo + Vale Alimentação',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 500),
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: poderFinanceiro >= 0
                          ? const Color(0xFF43A047)
                          : const Color(0xFFE53935),
                    ),
                    child: Text(_formatCurrency(animatedPoderFinanceiro)),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Detalhes: Saldo + Vale
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '💵 Saldo',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          Text(
                            _formatCurrency(saldo),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: saldo >= 0
                                  ? const Color(0xFF43A047)
                                  : const Color(0xFFE53935),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '🍽️ Vale Alimentação',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          Text(
                            _formatCurrency(valeAlimentacao),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: valeAlimentacao > 0
                                  ? const Color(0xFFFFA726)
                                  : Colors.grey.shade400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Barra de Progresso
              _buildProgressBar(animatedScore / 100),

              const SizedBox(height: 16),

              // Detalhes Financeiros
              Row(
                children: [
                  _buildInfoItem(
                    '💰 Receitas',
                    _formatCurrency(widget.viewModel.receitasMes),
                    const Color(0xFF43A047),
                  ),
                  const SizedBox(width: 8),
                  _buildInfoItem(
                    '📉 Despesas',
                    _formatCurrency(widget.viewModel.despesasMes),
                    const Color(0xFFE53935),
                  ),
                  const SizedBox(width: 8),
                  _buildInfoItem(
                    '💳 Cartão',
                    '${(widget.viewModel.percentualCartao * 100).toStringAsFixed(0)}%',
                    Colors.blue,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProgressBar(double porcentagem) {
    final boundedPorcentagem = porcentagem.clamp(0.0, 1.0);

    return Column(
      children: [
        SizedBox(
          height: 8,
          width: double.infinity,
          child: Stack(
            children: [
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              if (boundedPorcentagem > 0)
                FractionallySizedBox(
                  widthFactor: boundedPorcentagem,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF43A047),
                          Color(0xFFFFC107),
                          Color(0xFFFF9800),
                          Color(0xFFE53935),
                        ],
                        stops: [0.0, 0.3, 0.6, 0.9],
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildMarker('0'),
            _buildMarker('25'),
            _buildMarker('50'),
            _buildMarker('75'),
            _buildMarker('100'),
          ],
        ),
      ],
    );
  }

  Widget _buildMarker(String label) {
    return Text(
      label,
      style: TextStyle(color: Colors.grey.shade400, fontSize: 8),
    );
  }

  Widget _buildInfoItem(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 10),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                color: Colors.grey.shade800,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  List<String> _getMessages() {
    final poderFinanceiro = _poderFinanceiro;
    final saldo = widget.viewModel.saldoDisponivel;
    final vale = widget.viewModel.saldoValeAlimentacao;
    final messages = <String>[];

    if (poderFinanceiro > 500) {
      messages.add('💚 Você tem um ótimo poder financeiro!');
      messages.add('📈 Continue assim! Mantenha o controle.');
    } else if (poderFinanceiro >= 0) {
      messages.add('🟡 Você está no limite do mês.');
      messages.add('💡 Dica: Reveja gastos supérfluos.');
    } else if (poderFinanceiro >= -500) {
      messages.add('🟠 Seu poder financeiro está negativo.');
      messages.add('💡 Dica: Priorize contas essenciais.');
    } else if (poderFinanceiro >= -3000) {
      messages.add('🔴 Recomendamos reduzir despesas.');
      messages.add('📋 Organize um plano para sair do vermelho.');
    } else {
      messages.add('🚨 Sua situação financeira é crítica.');
      messages.add('💪 É hora de agir. Procure ajuda financeira.');
    }

    if (vale > 0 && saldo < 0) {
      messages.add(
        '🍽️ Seu vale-alimentação está ajudando! Use com sabedoria.',
      );
    } else if (vale > 0) {
      messages.add(
        '🍽️ Você tem ${_formatCurrency(vale)} disponível no vale-alimentação.',
      );
    }

    if (widget.viewModel.percentualCartao > 0.7) {
      messages.add('💳 Evite novas compras no cartão.');
    }

    if (widget.viewModel.contasAPagar > 0) {
      messages.add(
        '📋 Organize ${widget.viewModel.quantidadeContasAPagar} contas a pagar.',
      );
    }

    return messages;
  }

  String _formatCurrency(double value) {
    final formatted = value.toStringAsFixed(2).replaceAll('.', ',');
    return 'R\$ $formatted';
  }
}
