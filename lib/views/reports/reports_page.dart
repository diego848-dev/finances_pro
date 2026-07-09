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

class _ReportsViewState extends State<_ReportsView> {
  late final PageController _pageController;
  int _currentPage = 0;
  bool _connected = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_connected) {
      return;
    }

    _connected = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }

      context.read<RelatoriosViewModel>().conectar(
            transacaoViewModel: context.read<TransacaoViewModel>(),
            categoriaViewModel: context.read<CategoriaViewModel>(),
          );
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Relatórios'),
      ),
      body: Consumer<RelatoriosViewModel>(
        builder: (context, viewModel, child) {
          if (viewModel.isLoading && !viewModel.inicializado) {
            return const Center(child: CircularProgressIndicator());
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final horizontalPadding = constraints.maxWidth >= 900 ? 28.0 : 16.0;
              final chartHeight = constraints.maxWidth >= 900 ? 460.0 : 380.0;

              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
                builder: (context, animation, child) {
                  return Opacity(
                    opacity: animation,
                    child: Transform.translate(
                      offset: Offset(0, 26 * (1 - animation)),
                      child: child,
                    ),
                  );
                },
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    18,
                    horizontalPadding,
                    24,
                  ),
                  child: Column(
                    children: [
                      _PeriodSelector(viewModel: viewModel),
                      const SizedBox(height: 18),
                      Expanded(
                        child: Card(
                          elevation: 1.5,
                          clipBehavior: Clip.antiAlias,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                            child: Column(
                              children: [
                                Expanded(
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 320),
                                    switchInCurve: Curves.easeOutCubic,
                                    switchOutCurve: Curves.easeInCubic,
                                    transitionBuilder: (child, animation) {
                                      return FadeTransition(
                                        opacity: animation,
                                        child: child,
                                      );
                                    },
                                    child: PageView(
                                      key: ValueKey(viewModel.filtroKey),
                                      controller: _pageController,
                                      onPageChanged: (value) {
                                        setState(() {
                                          _currentPage = value;
                                        });
                                      },
                                      children: [
                                        _ChartPage(
                                          title: 'Evolução do Saldo',
                                          child: SizedBox(
                                            height: chartHeight,
                                            child: BalanceEvolutionLineChart(
                                              pontos: viewModel.saldoEvolucao,
                                              lineColor: viewModel.corSaldoEvolucao,
                                            ),
                                          ),
                                        ),
                                        _ChartPage(
                                          title: 'Gastos por Categoria',
                                          child: SizedBox(
                                            height: chartHeight,
                                            child: ExpensesByCategoryPieChart(
                                              items: viewModel.resumoCategorias,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(2, (index) {
                                    final selected = index == _currentPage;
                                    return AnimatedContainer(
                                      duration: const Duration(milliseconds: 220),
                                      curve: Curves.easeOutCubic,
                                      width: selected ? 26 : 9,
                                      height: 9,
                                      margin: const EdgeInsets.symmetric(horizontal: 4),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? Theme.of(context).colorScheme.primary
                                            : Theme.of(context)
                                                .colorScheme
                                                .outlineVariant,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                    );
                                  }),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({required this.viewModel});

  final RelatoriosViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SegmentedButton<RelatorioPeriodo>(
          showSelectedIcon: false,
          segments: [
            for (final entry in RelatoriosViewModel.labelsPeriodo.entries)
              ButtonSegment<RelatorioPeriodo>(
                value: entry.key,
                label: Text(entry.value),
              ),
          ],
          selected: {viewModel.periodoSelecionado},
          onSelectionChanged: (selection) {
            viewModel.selecionarPeriodo(selection.first);
          },
        ),
      ),
    );
  }
}

class _ChartPage extends StatelessWidget {
  const _ChartPage({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 12),
          Expanded(child: child),
        ],
      ),
    );
  }
}