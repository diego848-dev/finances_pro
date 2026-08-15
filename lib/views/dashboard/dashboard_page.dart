import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'widgets/smart_balance_indicator.dart';

import '../../models/transacao_model.dart';
import '../../core/ai/models/financial_ai_models.dart';
import '../../viewmodels/dashboard_viewmodel.dart';
import '../../viewmodels/pending_launch_viewmodel.dart';
import '../../viewmodels/ai_assistant_viewmodel.dart';
import '../credit_cards/credit_cards_page.dart';
import '../food_cards/food_cards_page.dart';
import '../ai/ai_assistant_page.dart';
import '../notifications/historico_comunicacoes_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with AutomaticKeepAliveClientMixin, TickerProviderStateMixin {
  final PageController _pageController = PageController(viewportFraction: 0.92);
  static const String _hideSaldoKey = 'dashboard_hide_saldo_v1';

  bool _isVisible = true;
  bool _hideSaldo = false;
  late AnimationController _animationController;
  Timer? _aiLiveTimer;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _loadHideSaldoPreference();
    _aiLiveTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted) return;
      context.read<AIAssistantViewModel>().advanceSmartTip();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isVisible) _animationController.forward(from: 0.0);
    });
  }

  @override
  void dispose() {
    _aiLiveTimer?.cancel();
    _animationController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isVisible = ModalRoute.of(context)?.isCurrent ?? true;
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

  Widget _buildSaldoDisplay(double value, TextStyle style) {
    if (_hideSaldo) {
      return Text('••••••', style: style);
    }
    return _buildAnimatedCurrency(context, value, style);
  }

  Future<void> _toggleSaldoVisibility() async {
    setState(() {
      _hideSaldo = !_hideSaldo;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hideSaldoKey, _hideSaldo);
  }

  Future<void> _loadHideSaldoPreference() async {
    final prefs = await SharedPreferences.getInstance();
    final hidden = prefs.getBool(_hideSaldoKey) ?? false;
    if (!mounted) return;
    setState(() {
      _hideSaldo = hidden;
    });
  }

  String _mesAnoAtual() {
    const meses = [
      'Janeiro',
      'Fevereiro',
      'Março',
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

  Widget _buildAnimatedCurrency(
    BuildContext context,
    double value,
    TextStyle style,
  ) {
    final rollingStyle = style.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return TweenAnimationBuilder<double>(
      key: ValueKey('saldo_${value.toStringAsFixed(2)}'),
      tween: Tween<double>(begin: 0, end: value),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutExpo,
      builder: (context, animatedValue, child) {
        final text = _formatCurrency(animatedValue);

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(text.length, (index) {
            final char = text[index];
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutBack,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, animation) {
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.8),
                    end: Offset.zero,
                  ).animate(animation),
                  child: FadeTransition(opacity: animation, child: child),
                );
              },
              child: Text(
                char,
                key: ValueKey('$index-$char-${value.toStringAsFixed(2)}'),
                style: rollingStyle,
              ),
            );
          }),
        );
      },
    );
  }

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
    if (ano == now.year && mesNum == now.month) {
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

    if (ano == now.year) return const SizedBox.shrink();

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
    super.build(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Finances Pro'),
        elevation: 0,
        backgroundColor: const Color(0xFF2E7D32),
        actions: [
          Consumer<PendingLaunchViewModel>(
            builder: (context, viewModel, child) {
              return Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined),
                    tooltip: 'Notificações',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const HistoricoComunicacoesPage(),
                        ),
                      );
                    },
                  ),
                  if (viewModel.unresolvedCount > 0)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        child: Text(
                          viewModel.unresolvedCount > 99
                              ? '99+'
                              : '${viewModel.unresolvedCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Consumer<DashboardViewModel>(
          builder: (context, viewModel, child) {
            if (_isVisible) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _animationController.forward(from: 0.0);
              });
            }

            final pages = <Widget>[];
            for (final cardId in viewModel.dashboardCardOrder) {
              if (cardId == DashboardViewModel.cardSaldo) {
                pages.add(_buildSaldoPage(viewModel));
                continue;
              }
              if (cardId == DashboardViewModel.cardCredito &&
                  viewModel.showCreditCard) {
                pages.add(_buildCreditCardPage(viewModel));
                continue;
              }
              if (cardId == DashboardViewModel.cardVale &&
                  viewModel.showFoodCard) {
                pages.add(_buildFoodCardPage(viewModel));
                continue;
              }
              if (cardId == DashboardViewModel.cardIA && viewModel.showAICard) {
                pages.add(_buildAICard());
              }
            }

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
                              'Deslize entre os cards. A ordem pode ser ajustada em Configurações.',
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
                        height: 310,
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

  Widget _buildSaldoPage(DashboardViewModel viewModel) {
    final saldoColor = _saldoColor(viewModel.saldoAtual);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_saldoBackground(viewModel.saldoAtual), Colors.white],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: saldoColor.withValues(alpha: 0.3)),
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
          Row(
            children: [
              const Text(
                'Saldo Atual',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const Spacer(),
              IconButton(
                onPressed: _toggleSaldoVisibility,
                icon: Icon(
                  _hideSaldo ? Icons.visibility_off : Icons.visibility,
                  size: 18,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
              Icon(
                Icons.account_balance_wallet_rounded,
                size: 18,
                color: saldoColor,
              ),
            ],
          ),
          const SizedBox(height: 6),
          _buildSaldoDisplay(
            viewModel.saldoAtual,
            TextStyle(
              fontSize: 32,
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
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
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
            style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 10),
          ),
          const Divider(height: 14, thickness: 1),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.receipt_long, size: 18, color: Colors.orange),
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
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const CreditCardsPage())),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A237E), Color(0xFF0D47A1), Color(0xFF1565C0)],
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
                        'Total em Aberto',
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
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const FoodCardsPage())),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1B5E20), Color(0xFF2E7D32), Color(0xFF388E3C)],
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

  Widget _buildAICard() {
    return Consumer<AIAssistantViewModel>(
      builder: (context, aiViewModel, child) {
        final insight = aiViewModel.currentInsight;
        final theme = Theme.of(context);
        final cs = theme.colorScheme;
        final status = aiViewModel.aiCardStatus;
        final updatedAt = aiViewModel.lastInsightAt != null
            ? _formatTime(aiViewModel.lastInsightAt!)
            : '--:--';

        final title = insight?.title ?? 'Assistente Financeiro';
        final message = aiViewModel.isAnalyzingAICard
            ? 'Analisando dados...'
            : insight?.message ??
                  (aiViewModel.currentSnapshot != null
                      ? 'Saldo disponível ${_formatCurrency(aiViewModel.currentSnapshot!.saldoDisponivel)} • Receitas ${_formatCurrency(aiViewModel.currentSnapshot!.receitasMes)} • Despesas ${_formatCurrency(aiViewModel.currentSnapshot!.despesasMes)}'
                      : 'Analisando seus dados financeiros...');

        final events = aiViewModel.currentEvents;

        return InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const AIAssistantPage())),
          child: _BreathingCard(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: cs.outline.withOpacity(0.12)),
                boxShadow: [
                  BoxShadow(
                    color: Theme.of(context).shadowColor.withOpacity(0.12),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            fontSize: 15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: status == 'Ativo'
                                  ? Colors.greenAccent
                                  : Colors.orangeAccent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            status,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white60,
                              fontWeight: FontWeight.w500,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '• $updatedAt',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white38,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: _AICardInsightRotator(
                        message: message,
                        snapshot: aiViewModel.currentSnapshot,
                        events: events,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: Colors.white.withOpacity(0.06),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '🤖 IA analisa seus dados',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white38,
                            fontSize: 10,
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: Colors.white24,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class _AICardInsightRotator extends StatefulWidget {
  const _AICardInsightRotator({
    required this.message,
    required this.snapshot,
    required this.events,
  });

  final String message;
  final FinancialSnapshot? snapshot;
  final List<String> events;

  @override
  State<_AICardInsightRotator> createState() => _AICardInsightRotatorState();
}

class _AICardInsightRotatorState extends State<_AICardInsightRotator> {
  static const _rotationInterval = Duration(seconds: 16);
  late List<String> _messages;
  int _currentIndex = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _messages = _buildInsightMessages();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant _AICardInsightRotator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.message != oldWidget.message ||
        widget.snapshot != oldWidget.snapshot ||
        widget.events != oldWidget.events) {
      _messages = _buildInsightMessages();
      _currentIndex = 0;
      _restartTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    if (_messages.length <= 1) return;
    _timer = Timer.periodic(_rotationInterval, (_) {
      if (!mounted) return;
      setState(() {
        _currentIndex = (_currentIndex + 1) % _messages.length;
      });
    });
  }

  void _restartTimer() {
    _timer?.cancel();
    _startTimer();
  }

  List<String> _buildInsightMessages() {
    final items = <String>[];
    final trimmed = _normalizeText(widget.message);
    if (trimmed.isNotEmpty) {
      items.add(trimmed);
    }

    final snapshot = widget.snapshot;
    if (snapshot != null) {
      items.addAll(_buildSnapshotInsights(snapshot));
    }

    if (items.isEmpty) {
      items.add('Aguardando análise completa dos dados financeiros.');
    }

    final uniqueItems = <String>{};
    final filtered = <String>[];
    for (final item in items) {
      final normalized = _normalizeText(item);
      if (normalized.isEmpty || uniqueItems.contains(normalized)) continue;
      uniqueItems.add(normalized);
      filtered.add(normalized);
      if (filtered.length >= 4) break;
    }

    return filtered.isNotEmpty
        ? filtered
        : ['Aguardando análise completa dos dados financeiros.'];
  }

  List<String> _buildSnapshotInsights(FinancialSnapshot snapshot) {
    final insights = <String>[];

    if (snapshot.saldoDisponivel < 0) {
      insights.add(
        'Saldo disponível negativo em ${_formatCurrency(snapshot.saldoDisponivel)}; reduza despesas urgentes e priorize contas a pagar.',
      );
    }

    if (snapshot.previsaoDiasParaSaldoNegativo != null) {
      insights.add(
        'Saldo previsto ficará negativo em ${snapshot.previsaoDiasParaSaldoNegativo} dias se os gastos atuais continuarem.',
      );
    }

    if (snapshot.percentualUsoLimiteCartao >= 0.8) {
      insights.add(
        'Cartão no limite: ${(snapshot.percentualUsoLimiteCartao * 100).toStringAsFixed(0)}% utilizado; minimize novas despesas no crédito.',
      );
    }

    if (snapshot.totalContasVencendoAmanha > 0) {
      insights.add(
        'Há ${snapshot.totalContasVencendoAmanha.toInt()} conta(s) vencendo em breve; revise pagamentos para evitar aperto de caixa.',
      );
    }

    if (snapshot.despesasMes > snapshot.receitasMes) {
      final diff = snapshot.despesasMes - snapshot.receitasMes;
      insights.add(
        'Despesas do mês superam receitas em ${_formatCurrency(diff)}; ajuste despesas variáveis e recorrentes.',
      );
    }

    if (snapshot.nextSalaryAmount != null && snapshot.nextSalaryDate != null) {
      insights.add(
        'Próxima receita de ${_formatCurrency(snapshot.nextSalaryAmount!)} prevista para ${snapshot.nextSalaryDate}; planeje gastos até lá.',
      );
    }

    if (snapshot.gastoMedioDiarioMes > snapshot.podeGastarPorDia) {
      insights.add(
        'Gasto médio diário está acima da margem segura (${_formatCurrency(snapshot.podeGastarPorDia)}); reduza despesas não essenciais.',
      );
    }

    if (snapshot.economiaMes > snapshot.economiaMesAnterior) {
      insights.add(
        'Economia melhorou em relação ao mês anterior; mantenha foco em categorias prioritárias.',
      );
    }

    final topCategory = snapshot.maiorCategoriaDespesaMes;
    if (topCategory != null && snapshot.despesasMes > 0) {
      final percent = (topCategory.amount / snapshot.despesasMes * 100)
          .toStringAsFixed(0);
      insights.add(
        'Maior gasto está em ${topCategory.categoryName}, representando ${percent}% das despesas deste mês.',
      );
    }

    if (insights.isEmpty) {
      insights.add(
        'Reveja contas futuras e preserve o saldo disponível para proteger o fluxo de caixa.',
      );
    }

    return insights;
  }

  String _normalizeText(String text) {
    final cleaned = text
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    const maxLength = 160;
    if (cleaned.length <= maxLength) return cleaned;
    return '${cleaned.substring(0, maxLength - 1).trimRight()}…';
  }

  String _formatCurrency(double value) {
    final formatted = value.abs().toStringAsFixed(2).replaceAll('.', ',');
    final prefix = value < 0 ? '-' : '';
    return 'R\$ $prefix$formatted';
  }

  @override
  Widget build(BuildContext context) {
    final current = _messages[_currentIndex];
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 550),
      switchInCurve: Curves.easeIn,
      switchOutCurve: Curves.easeOut,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SizeTransition(
            sizeFactor: animation,
            axisAlignment: -1.0,
            child: child,
          ),
        );
      },
      child: Container(
        key: ValueKey(current),
        width: double.infinity,
        alignment: Alignment.topLeft,
        child: Text(
          current,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Colors.white,
            height: 1.35,
            fontSize: 13.5,
          ),
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _BreathingCard extends StatefulWidget {
  const _BreathingCard({required this.child});

  final Widget child;

  @override
  State<_BreathingCard> createState() => _BreathingCardState();
}

class _BreathingCardState extends State<_BreathingCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _scale = Tween<double>(
      begin: 1.0,
      end: 1.005,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scale,
      builder: (context, child) {
        return Transform.scale(scale: _scale.value, child: child);
      },
      child: widget.child,
    );
  }
}
