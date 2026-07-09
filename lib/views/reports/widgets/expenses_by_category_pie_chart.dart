import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../viewmodels/relatorios_viewmodel.dart';

class ExpensesByCategoryPieChart extends StatefulWidget {
  const ExpensesByCategoryPieChart({
    super.key,
    required this.items,
  });

  final List<ResumoCategoriaRelatorio> items;

  @override
  State<ExpensesByCategoryPieChart> createState() =>
      _ExpensesByCategoryPieChartState();
}

class _ExpensesByCategoryPieChartState extends State<ExpensesByCategoryPieChart> {
  int? _touchedIndex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compact = screenWidth < 760;
    final highlightedItem = _touchedIndex != null &&
        _touchedIndex! >= 0 &&
        _touchedIndex! < widget.items.length
      ? widget.items[_touchedIndex!]
      : null;

    if (widget.items.isEmpty) {
      return SizedBox(
        height: 320,
        child: Center(
          child: Text(
            'Nenhuma despesa encontrada no período selecionado.',
            style: theme.textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 300,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      setState(() {
                        _touchedIndex = response?.touchedSection?.touchedSectionIndex;
                      });
                    },
                  ),
                  sectionsSpace: 3,
                  centerSpaceRadius: compact ? 52 : 62,
                  sections: [
                    for (var index = 0; index < widget.items.length; index++)
                      PieChartSectionData(
                        color: widget.items[index].cor,
                        value: widget.items[index].totalGasto,
                        radius: _touchedIndex == index
                            ? (compact ? 98 : 108)
                            : (compact ? 88 : 96),
                        title: widget.items[index].percentualSobreTotal >= 8
                            ? '${widget.items[index].percentualSobreTotal.toStringAsFixed(0)}%'
                            : '',
                        titleStyle: theme.textTheme.labelLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: highlightedItem == null
                    ? Text(
                        'Toque\nna fatia',
                        key: const ValueKey('hint'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    : Padding(
                        key: ValueKey(highlightedItem.nomeCategoria),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              highlightedItem.nomeCategoria,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatarMoeda(highlightedItem.totalGasto),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium,
                            ),
                            Text(
                              '${highlightedItem.percentualSobreTotal.toStringAsFixed(1).replaceAll('.', ',')}%',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Column(
          children: [
            for (var index = 0; index < widget.items.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: widget.items[index].cor,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.items[index].nomeCategoria,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    Text(
                      _formatarMoeda(widget.items[index].totalGasto),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight:
                            _touchedIndex == index ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 56,
                      child: Text(
                        '${widget.items[index].percentualSobreTotal.toStringAsFixed(1).replaceAll('.', ',')}%',
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  static String _formatarMoeda(double valor) {
    final inteiro = valor.truncate();
    final centavos = ((valor - inteiro) * 100).round().toString().padLeft(2, '0');
    final grupos = <String>[];
    var restante = inteiro;

    if (restante == 0) {
      grupos.add('0');
    }

    while (restante > 0) {
      final grupo = (restante % 1000).toString();
      restante ~/= 1000;
      grupos.add(restante > 0 ? grupo.padLeft(3, '0') : grupo);
    }

    return 'R\$ ${grupos.reversed.join('.')},$centavos';
  }
}