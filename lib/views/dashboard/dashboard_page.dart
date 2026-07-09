import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'widgets/smart_balance_indicator.dart';

import '../../models/transacao_model.dart';
import '../../viewmodels/dashboard_viewmodel.dart';
import '../credit_cards/credit_cards_page.dart';
import '../food_cards/food_cards_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final PageController _pageController = PageController(viewportFraction: 0.92);

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Color _saldoColor(double saldo) {
    if (saldo < 0) return const Color(0xFFEF5350);
    if (saldo < 500) return const Color(0xFFFFCA28);
    return const Color(0xFF66BB6A);
  }

  Color _saldoBackground(double saldo) {
    return _saldoColor(saldo).withValues(alpha: 0.12);
  }

  String _formatCurrency(double value) {
    final formatted = value.toStringAsFixed(2).replaceAll('.', ',');
    return 'R\$ $formatted';
  }

  String _mesAnoAtual() {
    const meses = [
      'Janeiro',
      'Fevereiro',
      'Marco',
      'Abril',
      'Maio',
      'Junho',
      'Julho',
      'Agosto',
      'Setembro',
      'Outubro',
      'Novembro',
      'Dezembro',
    ];

    final now = DateTime.now();
    return '${meses[now.month - 1]} ${now.year}';
  }

  String _formatDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return '--/--/----';
    final dia = date.day.toString().padLeft(2, '0');
    final mes = date.month.toString().padLeft(2, '0');
    return '$dia/$mes/${date.year}';
  }

  // ============================================
  // ANIMAÇÃO DE NÚMERO GIRANDO (SLOT MACHINE)
  // ============================================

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

  // ============================================
  // MÉTODOS PARA EXIBIR TRANSAÇÕES E RESUMOS
  // ============================================

  Widget _buildTransactionTile(dynamic item) {
    if (item is Map<String, dynamic> && item['tipo'] == 'resumo_mes') {
      return _buildResumoMes(item);
    }

    if (item is Map<String, dynamic> && item['tipo'] == 'resumo_ano') {
      return _buildResumoAno(item);
    }

    if (item is TransacaoModel) {
      return _buildTransactionTileFromModel(item);
    }

    return const SizedBox.shrink();
  }

  Widget _buildResumoMes(Map<String, dynamic> resumo) {
    final totalDespesas = resumo['totalDespesas'] as double;
    final totalReceitas = resumo['totalReceitas'] as double;

    final mes = resumo['mes'] as String;
    final partes = mes.split('-');
    final ano = int.parse(partes[0]);
    final mesNum = int.parse(partes[1]);

    final now = DateTime.now();
    final mesAtual = now.month;
    final anoAtual = now.year;

    if (ano == anoAtual && mesNum == mesAtual) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.calendar_month, color: Colors.grey[600], size: 20),
                  const SizedBox(width: 8),
                  Text(
                    resumo['titulo'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              Text(
                _formatCurrency(totalDespesas),
                style: const TextStyle(
                  color: Color(0xFFE53935),
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Receitas: ${_formatCurrency(totalReceitas)}',
                style: const TextStyle(color: Color(0xFF43A047), fontSize: 12),
              ),
              Text(
                'Despesas: ${_formatCurrency(totalDespesas)}',
                style: const TextStyle(color: Color(0xFFE53935), fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResumoAno(Map<String, dynamic> resumo) {
    final totalDespesas = resumo['totalDespesas'] as double;
    final totalReceitas = resumo['totalReceitas'] as double;

    final ano = resumo['ano'] as int;
    final now = DateTime.now();
    final anoAtual = now.year;

    if (ano == anoAtual) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.blue[200]!),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.calendar_today, color: Colors.blue, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'ANO ${resumo['titulo']}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
              Text(
                _formatCurrency(totalDespesas),
                style: const TextStyle(
                  color: Color(0xFFE53935),
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Receitas: ${_formatCurrency(totalReceitas)}',
                style: const TextStyle(color: Color(0xFF43A047), fontSize: 12),
              ),
              Text(
                'Despesas: ${_formatCurrency(totalDespesas)}',
                style: const TextStyle(color: Color(0xFFE53935), fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionTileFromModel(TransacaoModel transacao) {
    final data = DateTime.tryParse(transacao.data);
    final dateText = data != null
        ? '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}'
        : transacao.data;

    final valueText = transacao.valor.toStringAsFixed(2).replaceAll('.', ',');
    final color = transacao.tipo == 'Receita'
        ? const Color(0xFF43A047)
        : const Color(0xFFE53935);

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
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(
            transacao.tipo == 'Receita'
                ? Icons.arrow_upward_rounded
                : Icons.arrow_downward_rounded,
            color: color,
          ),
        ),
        title: Text(
          transacao.descricao,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(dateText, style: const TextStyle(fontSize: 12)),
          ),
        ),
        trailing: Text(
          'R\$ $valueText',
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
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
            final pages = <Widget>[
              _buildSaldoPage(viewModel),
              if (viewModel.showCreditCard) _buildCreditCardPage(viewModel),
              if (viewModel.showFoodCard) _buildFoodCardPage(viewModel),
            ];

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
                          const Color(0xFFF6FAFF),
                          Colors.white,
                        ],
                      ),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _mesAnoAtual(),
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.blueGrey.shade600,
                                letterSpacing: 0.4,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Sua Visao Financeira',
                              style: TextStyle(
                                fontSize: 30,
                                height: 1.1,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Deslize entre os cards para ver saldo, credito e vale.',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.black54,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 260,
                        child: PageView.builder(
                          itemCount: pages.length,
                          controller: _pageController,
                          itemBuilder: (context, index) => Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: pages[index],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      if (viewModel.showSmartIndicator)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: SmartBalanceIndicator(viewModel: viewModel),
                        ),

                      const SizedBox(height: 16),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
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
                      ),
                      const SizedBox(height: 14),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _infoCard(
                          'Saldo previsto',
                          viewModel.saldoPrevisto,
                          const Color(0xFF1E88E5),
                          Icons.show_chart,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: const [
                                Icon(Icons.history_rounded, size: 20),
                                SizedBox(width: 8),
                                Text(
                                  'Ultimos lancamentos',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (viewModel.ultimosLancamentos.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.black.withValues(alpha: 0.08),
                                  ),
                                ),
                                child: const Text('Nenhuma transacao recente.'),
                              )
                            else
                              Column(
                                children: viewModel.ultimosLancamentos
                                    .map((item) => _buildTransactionTile(item))
                                    .toList(),
                              ),
                          ],
                        ),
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

  // ============================================
  // NOVO CARD DE SALDO COM CONTAS A PAGAR (AJUSTADO)
  // ============================================

  Widget _buildSaldoPage(DashboardViewModel viewModel) {
    final saldoColor = _saldoColor(viewModel.saldoAtual);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _saldoBackground(viewModel.saldoAtual),
            Colors.white,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: saldoColor.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: saldoColor.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ==========================================
          // SALDO ATUAL
          // ==========================================
          Row(
            children: [
              const Text(
                'Saldo Atual',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: saldoColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.account_balance_wallet_rounded,
                  size: 16,
                  color: saldoColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _buildAnimatedCurrency(
            context,
            viewModel.saldoAtual,
            TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: saldoColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            viewModel.saldoAtual >= 0
                ? '💰 Você está no azul!'
                : '⚠️ Atenção: saldo negativo!',
            style: TextStyle(
              color: Colors.blueGrey.shade700,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          
          const Divider(height: 16, thickness: 1),

          // ==========================================
          // SALDO DISPONÍVEL
          // ==========================================
          Row(
            children: [
              const Icon(
                Icons.account_balance,
                size: 18,
                color: Colors.blueGrey,
              ),
              const SizedBox(width: 6),
              const Text(
                'Saldo Disponível',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              _buildAnimatedCurrency(
                context,
                viewModel.saldoDisponivel,
                TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: viewModel.saldoDisponivel >= 0 
                      ? const Color(0xFF43A047) 
                      : const Color(0xFFE53935),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            viewModel.saldoDisponivel >= 0
                ? '✅ Valor disponível após contas futuras'
                : '❌ Atenção: você tem mais contas do que saldo disponível',
            style: TextStyle(
              color: Colors.blueGrey.shade600,
              fontSize: 10,
            ),
          ),

          const Divider(height: 14, thickness: 1),

          // ==========================================
          // CONTAS A PAGAR
          // ==========================================
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.receipt_long,
                size: 18,
                color: Colors.orange,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Contas a Pagar',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          '${viewModel.quantidadeContasAPagar} contas • ',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.blueGrey,
                          ),
                        ),
                        _buildAnimatedCurrency(
                          context,
                          viewModel.contasAPagar,
                          const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                      ],
                    ),
                    if (viewModel.proximoVencimentoConta.isNotEmpty)
                      Text(
                        '📅 Próximo vencimento: ${_formatDate(viewModel.proximoVencimentoConta)}',
                        style: TextStyle(
                          color: Colors.blueGrey.shade600,
                          fontSize: 10,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCreditCardPage(DashboardViewModel viewModel) {
    final valorFatura = viewModel.proximaFaturaValor;
    final limiteTotal = viewModel.limiteTotalCartoes;
    final percentualFatura = limiteTotal > 0
        ? (valorFatura / limiteTotal)
        : 0.0;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const CreditCardsPage()));
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF1A237E),
              const Color(0xFF0D47A1),
              const Color(0xFF1565C0),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1E88E5).withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '💳 Cartão de Crédito',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${(percentualFatura * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Valor da Fatura',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatCurrency(valorFatura),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Limite Total',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatCurrency(limiteTotal),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
              child: Row(
                children: [
                  Container(
                    width:
                        percentualFatura *
                        MediaQuery.of(context).size.width *
                        0.2,
                    decoration: BoxDecoration(
                      color: percentualFatura > 0.8
                          ? Colors.redAccent
                          : Colors.greenAccent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Vencimento',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDate(viewModel.proximoVencimentoFatura),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_ios,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFoodCardPage(DashboardViewModel viewModel) {
    final saldo = viewModel.saldoValeAlimentacao;
    final status = saldo > 0 ? 'Disponível' : 'Sem Saldo';
    final statusColor = saldo > 0 ? Colors.greenAccent : Colors.orangeAccent;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const FoodCardsPage()));
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF1B5E20),
              const Color(0xFF2E7D32),
              const Color(0xFF388E3C),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF43A047).withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '🍽️ Vale Alimentação',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Saldo Disponível',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatCurrency(saldo),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                  child: const Icon(
                    Icons.restaurant,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        color: Colors.white.withValues(alpha: 0.7),
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Próxima Recarga:',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    _formatDate(viewModel.dataProximaRecargaVale),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Toque para ver detalhes',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoCard(String title, double value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 17),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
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