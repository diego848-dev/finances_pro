import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/categoria_viewmodel.dart';
import '../../viewmodels/relatorios_viewmodel.dart';
import '../../viewmodels/transacao_viewmodel.dart';
import 'widgets/balance_evolution_line_chart.dart';
import 'widgets/expenses_by_category_pie_chart.dart';

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RelatoriosViewModel(),
      child: const _ReportsView(),
    );
  }
}

class _ReportsView extends StatefulWidget {
  const _ReportsView();

  @override
  State<_ReportsView> createState() => _ReportsViewState();
}

class _ReportsViewState extends State<_ReportsView>
    with TickerProviderStateMixin {
  late final PageController _pageController;
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;
  late final AnimationController _pulseController;

  int _currentPage = 0;
  bool _connected = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();

    // Animação de fade inicial
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOutCubic,
    );
    _fadeController.forward();

    // Animação de pulso para indicadores
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_connected) return;

    _connected = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      context.read<RelatoriosViewModel>().conectar(
        transacaoViewModel: context.read<TransacaoViewModel>(),
        categoriaViewModel: context.read<CategoriaViewModel>(),
      );
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _fadeController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  // Formatação de moeda sem intl
  String _formatCurrency(double value) {
    if (value == 0) return 'R\$ 0,00';

    final isNegative = value < 0;
    final absValue = value.abs();

    final parts = absValue.toStringAsFixed(2).split('.');
    final integerPart = parts[0];
    final decimalPart = parts[1];

    // Adiciona separadores de milhar
    final formattedInteger = _addThousandSeparator(integerPart);

    return '${isNegative ? '-' : ''}R\$ $formattedInteger,$decimalPart';
  }

  String _addThousandSeparator(String number) {
    final buffer = StringBuffer();
    final length = number.length;

    for (int i = 0; i < length; i++) {
      if (i > 0 && (length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(number[i]);
    }

    return buffer.toString();
  }

  // Formatação de data sem intl
  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/$year $hour:$minute';
  }

  String _formatDateShort(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month';
  }

  void _onPeriodChanged(
    RelatoriosViewModel viewModel,
    RelatorioPeriodo periodo,
  ) {
    viewModel.selecionarPeriodo(periodo);
    _pulseController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? colorScheme.surface : const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colorScheme.primary,
                    colorScheme.primary.withValues(alpha: 0.7),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.analytics_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Text('Relatórios'),
          ],
        ),
        elevation: 0,
        backgroundColor: isDark ? colorScheme.surface : Colors.white,
        foregroundColor: colorScheme.onSurface,
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded),
            tooltip: 'Exportar relatório',
            onPressed: () => _showExportDialog(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Consumer<RelatoriosViewModel>(
        builder: (context, viewModel, child) {
          // Estado de carregamento
          if (viewModel.isLoading && !viewModel.inicializado) {
            return _buildLoadingState(isDark, colorScheme);
          }

          // Estado vazio
          if (viewModel.inicializado && viewModel.ultimasTransacoes.isEmpty) {
            return _buildEmptyState(isDark, colorScheme);
          }

          return FadeTransition(
            opacity: _fadeAnimation,
            child: RefreshIndicator(
              color: colorScheme.primary,
              onRefresh: () => viewModel.carregarRelatorios(),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Cabeçalho
                    _buildHeader(viewModel, isDark, colorScheme),
                    const SizedBox(height: 16),

                    // Seletor de período
                    _buildPeriodSelector(viewModel, isDark, colorScheme),
                    const SizedBox(height: 20),

                    // Gráficos
                    _buildChartSection(viewModel, isDark, colorScheme),
                    const SizedBox(height: 20),

                    // Cards de resumo
                    _buildSummaryCards(viewModel, isDark, colorScheme),
                    const SizedBox(height: 16),

                    // Insights
                    _buildInsightsCard(viewModel, isDark, colorScheme),
                    const SizedBox(height: 16),

                    // Últimas transações
                    _buildRecentTransactions(viewModel, isDark, colorScheme),
                    const SizedBox(height: 16),

                    // Rodapé
                    _buildFooter(viewModel, isDark, colorScheme),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ==================== HEADER ====================
  Widget _buildHeader(
    RelatoriosViewModel viewModel,
    bool isDark,
    ColorScheme colorScheme,
  ) {
    final saldo = viewModel.saldoFinal;
    final isPositive = saldo >= 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dashboard Financeiro',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.grey.shade900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Atualizado ${_formatDate(DateTime.now())}',
                    style: TextStyle(
                      color: isDark
                          ? Colors.grey.shade500
                          : Colors.grey.shade500,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            // Badge de saldo
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isPositive
                          ? [Colors.green.shade400, Colors.green.shade600]
                          : [Colors.red.shade400, Colors.red.shade600],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: (isPositive ? Colors.green : Colors.red)
                            .withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPositive
                            ? Icons.trending_up_rounded
                            : Icons.trending_down_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        viewModel.saldoFinalFormat,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  // ==================== PERIOD SELECTOR ====================
  Widget _buildPeriodSelector(
    RelatoriosViewModel viewModel,
    bool isDark,
    ColorScheme colorScheme,
  ) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(4),
        children: RelatoriosViewModel.labelsPeriodo.entries.map((entry) {
          final isSelected = viewModel.periodoSelecionado == entry.key;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _onPeriodChanged(viewModel, entry.key),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOutCubic,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colorScheme.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: colorScheme.primary.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    entry.value,
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : isDark
                          ? Colors.grey.shade400
                          : Colors.grey.shade700,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ==================== CHART SECTION ====================
  Widget _buildChartSection(
    RelatoriosViewModel viewModel,
    bool isDark,
    ColorScheme colorScheme,
  ) {
    final pageTitles = ['Evolução do Saldo', 'Gastos por Categoria'];
    final pageIcons = [Icons.show_chart_rounded, Icons.pie_chart_rounded];

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
        ),
      ),
      color: isDark ? colorScheme.surface : Colors.white,
      child: Column(
        children: [
          // Cabeçalho do card
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    pageIcons[_currentPage],
                    color: colorScheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  pageTitles[_currentPage],
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                // Navegação
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.chevron_left_rounded,
                        color: _currentPage > 0
                            ? colorScheme.primary
                            : Colors.grey.shade400,
                      ),
                      onPressed: _currentPage > 0
                          ? () => _pageController.previousPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOutCubic,
                            )
                          : null,
                      iconSize: 28,
                    ),
                    Text(
                      '${_currentPage + 1}/2',
                      style: TextStyle(
                        color: isDark
                            ? Colors.grey.shade400
                            : Colors.grey.shade600,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.chevron_right_rounded,
                        color: _currentPage < 1
                            ? colorScheme.primary
                            : Colors.grey.shade400,
                      ),
                      onPressed: _currentPage < 1
                          ? () => _pageController.nextPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOutCubic,
                            )
                          : null,
                      iconSize: 28,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Gráficos
          SizedBox(
            height: 320,
            child: PageView(
              controller: _pageController,
              onPageChanged: (value) => setState(() => _currentPage = value),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: BalanceEvolutionLineChart(
                    pontos: viewModel.saldoEvolucao,
                    lineColor: viewModel.corSaldoEvolucao,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ExpensesByCategoryPieChart(
                    items: viewModel.resumoCategorias,
                  ),
                ),
              ],
            ),
          ),

          // Indicador de página
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(2, (index) {
                final isSelected = index == _currentPage;
                return GestureDetector(
                  onTap: () => _pageController.animateToPage(
                    index,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOutCubic,
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: isSelected ? 28 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colorScheme.primary
                          : (isDark
                                ? Colors.grey.shade700
                                : Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== SUMMARY CARDS ====================
  Widget _buildSummaryCards(
    RelatoriosViewModel viewModel,
    bool isDark,
    ColorScheme colorScheme,
  ) {
    final resumo = viewModel.resumoCategorias;
    final maiorGasto = resumo.isNotEmpty ? resumo.first.nomeCategoria : 'N/A';
    final totalCategorias = resumo.length;
    final totalTransacoes = viewModel.ultimasTransacoes.length;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
        ),
      ),
      color: isDark ? colorScheme.surface : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.summarize_rounded,
                  color: colorScheme.primary,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Text(
                  'Resumo do Período',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 2.2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: [
                _buildInfoTile(
                  'Receitas',
                  viewModel.totalReceitasFormat,
                  Icons.arrow_upward_rounded,
                  Colors.green,
                  isDark,
                ),
                _buildInfoTile(
                  'Despesas',
                  viewModel.totalDespesasFormat,
                  Icons.arrow_downward_rounded,
                  Colors.red,
                  isDark,
                ),
                _buildInfoTile(
                  'Saldo',
                  viewModel.saldoFinalFormat,
                  Icons.account_balance_wallet_rounded,
                  viewModel.saldoFinal >= 0 ? Colors.green : Colors.red,
                  isDark,
                ),
                _buildInfoTile(
                  'Maior Gasto',
                  maiorGasto,
                  Icons.shopping_bag_rounded,
                  Colors.orange,
                  isDark,
                ),
                _buildInfoTile(
                  'Categorias',
                  '$totalCategorias',
                  Icons.category_rounded,
                  Colors.purple,
                  isDark,
                ),
                _buildInfoTile(
                  'Transações',
                  '$totalTransacoes',
                  Icons.receipt_long_rounded,
                  Colors.blue,
                  isDark,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile(
    String label,
    String value,
    IconData icon,
    Color color,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.grey.shade900,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // ==================== INSIGHTS ====================
  Widget _buildInsightsCard(
    RelatoriosViewModel viewModel,
    bool isDark,
    ColorScheme colorScheme,
  ) {
    final insights = _generateInsights(viewModel);

    if (insights.isEmpty) return const SizedBox.shrink();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
        ),
      ),
      color: isDark ? colorScheme.surface : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.amber.shade400, Colors.orange.shade400],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Análise Inteligente',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.psychology_rounded,
                  color: Colors.amber.shade400,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...insights.map(
              (insight) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: insight.color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(insight.icon, size: 16, color: insight.color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        insight.message,
                        style: TextStyle(
                          color: isDark
                              ? Colors.grey.shade300
                              : Colors.grey.shade700,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_Insight> _generateInsights(RelatoriosViewModel viewModel) {
    final insights = <_Insight>[];

    // Saldo positivo/negativo
    if (viewModel.saldoFinal > 0) {
      insights.add(
        _Insight(
          icon: Icons.trending_up_rounded,
          color: Colors.green,
          message: '✅ Seu saldo está positivo: ${viewModel.saldoFinalFormat}',
        ),
      );
    } else if (viewModel.saldoFinal < 0) {
      insights.add(
        _Insight(
          icon: Icons.warning_amber_rounded,
          color: Colors.orange,
          message: '⚠️ Atenção: Seu saldo está negativo.',
        ),
      );
    } else {
      insights.add(
        _Insight(
          icon: Icons.info_outline_rounded,
          color: Colors.blue,
          message: 'ℹ️ Seu saldo está zerado no período.',
        ),
      );
    }

    // Categoria com maior gasto
    if (viewModel.resumoCategorias.isNotEmpty) {
      final maior = viewModel.resumoCategorias.first;
      insights.add(
        _Insight(
          icon: Icons.pie_chart_rounded,
          color: Colors.blue,
          message:
              '📊 ${maior.nomeCategoria} representa ${maior.percentualSobreTotal.toStringAsFixed(0)}% dos gastos.',
        ),
      );
    }

    // Média diária
    final dias = viewModel.saldoEvolucao.length;
    if (dias > 0 && viewModel.totalDespesas > 0) {
      final mediaDiaria = viewModel.totalDespesas / dias;
      insights.add(
        _Insight(
          icon: Icons.calculate_rounded,
          color: Colors.purple,
          message: '💰 Média diária de gastos: ${_formatCurrency(mediaDiaria)}',
        ),
      );
    }

    // Comparação receitas vs despesas
    if (viewModel.totalReceitas > 0 && viewModel.totalDespesas > 0) {
      if (viewModel.totalReceitas > viewModel.totalDespesas) {
        final economia = viewModel.totalReceitas - viewModel.totalDespesas;
        final percentual = ((economia / viewModel.totalReceitas) * 100)
            .toStringAsFixed(0);
        insights.add(
          _Insight(
            icon: Icons.savings_rounded,
            color: Colors.teal,
            message:
                '💎 Você economizou ${_formatCurrency(economia)} ($percentual%)',
          ),
        );
      } else if (viewModel.totalDespesas > viewModel.totalReceitas) {
        final excesso = viewModel.totalDespesas - viewModel.totalReceitas;
        final percentual = ((excesso / viewModel.totalReceitas) * 100)
            .toStringAsFixed(0);
        insights.add(
          _Insight(
            icon: Icons.warning_amber_rounded,
            color: Colors.red,
            message:
                '⚠️ Gastos excederam receitas em ${_formatCurrency(excesso)} ($percentual%)',
          ),
        );
      }
    }

    // Número de categorias
    if (viewModel.resumoCategorias.length > 5) {
      insights.add(
        _Insight(
          icon: Icons.category_rounded,
          color: Colors.indigo,
          message:
              '📋 Você tem gastos em ${viewModel.resumoCategorias.length} categorias diferentes.',
        ),
      );
    }

    return insights;
  }

  // ==================== RECENT TRANSACTIONS ====================
  Widget _buildRecentTransactions(
    RelatoriosViewModel viewModel,
    bool isDark,
    ColorScheme colorScheme,
  ) {
    final transactions = viewModel.ultimasTransacoes.take(5).toList();

    if (transactions.isEmpty) return const SizedBox.shrink();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
        ),
      ),
      color: isDark ? colorScheme.surface : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.history_rounded,
                  color: colorScheme.primary,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Text(
                  'Últimas Transações',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...transactions.map((t) {
              final isReceita = t.tipo == 'Receita';
              final date = DateTime.tryParse(t.data);
              final formattedDate = date != null
                  ? _formatDateShort(date)
                  : 'N/A';

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: (isReceita ? Colors.green : Colors.red)
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isReceita
                            ? Icons.arrow_downward_rounded
                            : Icons.arrow_upward_rounded,
                        color: isReceita ? Colors.green : Colors.red,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.descricao,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.grey.shade200
                                  : Colors.grey.shade800,
                              fontSize: 14,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            formattedDate,
                            style: TextStyle(
                              color: isDark
                                  ? Colors.grey.shade500
                                  : Colors.grey.shade500,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${isReceita ? '+' : '-'}${_formatCurrency(t.valor)}',
                      style: TextStyle(
                        color: isReceita ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  // ==================== FOOTER ====================
  Widget _buildFooter(
    RelatoriosViewModel viewModel,
    bool isDark,
    ColorScheme colorScheme,
  ) {
    final economia = viewModel.totalReceitas - viewModel.totalDespesas;
    final percentualEconomia = viewModel.totalReceitas > 0
        ? ((economia / viewModel.totalReceitas) * 100).toStringAsFixed(0)
        : '0';
    final maiorCategoria = viewModel.resumoCategorias.isNotEmpty
        ? viewModel.resumoCategorias.first.nomeCategoria
        : 'N/A';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
        ),
      ),
      color: isDark ? colorScheme.surface : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Resumo Financeiro',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildFooterRow(
              'Saldo',
              viewModel.saldoFinal >= 0 ? 'Positivo' : 'Negativo',
              viewModel.saldoFinal >= 0 ? Colors.green : Colors.red,
              isDark,
            ),
            const Divider(height: 20),
            _buildFooterRow(
              'Receitas',
              viewModel.totalReceitasFormat,
              Colors.green,
              isDark,
            ),
            const Divider(height: 20),
            _buildFooterRow(
              'Despesas',
              viewModel.totalDespesasFormat,
              Colors.red,
              isDark,
            ),
            const Divider(height: 20),
            _buildFooterRow(
              'Economia',
              '$percentualEconomia%',
              Colors.blue,
              isDark,
            ),
            const Divider(height: 20),
            _buildFooterRow(
              'Maior Categoria',
              maiorCategoria,
              Colors.orange,
              isDark,
            ),
            const Divider(height: 20),
            _buildFooterRow(
              'Transações',
              '${viewModel.ultimasTransacoes.length}',
              Colors.purple,
              isDark,
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Última atualização: ${_formatDate(DateTime.now())}',
                style: TextStyle(
                  color: isDark ? Colors.grey.shade600 : Colors.grey.shade500,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooterRow(String label, String value, Color color, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
            fontSize: 14,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  // ==================== STATES ====================
  Widget _buildLoadingState(bool isDark, ColorScheme colorScheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 60,
            height: 60,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Carregando seus dados...',
            style: TextStyle(
              color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDark, ColorScheme colorScheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.receipt_long_rounded,
                size: 48,
                color: colorScheme.primary.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Nenhuma transação encontrada',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Registre suas transações para ver os relatórios',
              style: TextStyle(
                color: isDark ? Colors.grey.shade500 : Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ==================== DIALOGS ====================
  void _showExportDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Exportar Relatório',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.table_chart_rounded),
              title: const Text('Planilha Excel'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Exportação para Excel selecionada.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// Modelo interno para insights
class _Insight {
  final IconData icon;
  final Color color;
  final String message;

  const _Insight({
    required this.icon,
    required this.color,
    required this.message,
  });
}
