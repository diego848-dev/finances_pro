import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../viewmodels/relatorios_viewmodel.dart';

class BalanceEvolutionLineChart extends StatelessWidget {
  const BalanceEvolutionLineChart({
    super.key,
    required this.pontos,
    required this.lineColor,
  });

  final List<SaldoEvolucaoPonto> pontos;
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (pontos.isEmpty) {
      return Center(
        child: Text(
          'Nenhuma movimentação no período selecionado.',
          style: theme.textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
      );
    }

    final spots = [
      for (var index = 0; index < pontos.length; index++)
        FlSpot(index.toDouble(), pontos[index].saldo),
    ];
    final minY = pontos.map((item) => item.saldo).reduce(min);
    final maxY = pontos.map((item) => item.saldo).reduce(max);
    final range = (maxY - minY).abs();
    final padding = range == 0 ? max(40.0, maxY.abs() * 0.15 + 10) : range * 0.18;

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (pontos.length - 1).toDouble(),
        minY: minY - padding,
        maxY: maxY + padding,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: _calcularIntervaloHorizontal(minY - padding, maxY + padding),
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.25),
              strokeWidth: 1,
            );
          },
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 58,
              interval: _calcularIntervaloHorizontal(minY - padding, maxY + padding),
              getTitlesWidget: (value, meta) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    _formatarMoedaCompacta(value),
                    style: theme.textTheme.bodySmall,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: _calcularIntervaloRotuloX(pontos.length),
              getTitlesWidget: (value, meta) {
                final index = value.round();
                if (index < 0 || index >= pontos.length) {
                  return const SizedBox.shrink();
                }

                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _formatarDataCurta(pontos[index].data),
                    style: theme.textTheme.bodySmall,
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final item = pontos[spot.x.toInt()];
                return LineTooltipItem(
                  '${_formatarDataCompleta(item.data)}\nSaldo: ${_formatarMoeda(item.saldo)}',
                  TextStyle(
                    color: theme.colorScheme.onInverseSurface,
                    fontWeight: FontWeight.w600,
                  ),
                );
              }).toList();
            },
          ),
          getTouchedSpotIndicator: (barData, indicators) {
            return indicators.map((index) {
              return TouchedSpotIndicatorData(
                FlLine(color: lineColor.withValues(alpha: 0.35), strokeWidth: 1.2),
                FlDotData(
                  getDotPainter: (spot, percent, bar, index) {
                    return FlDotCirclePainter(
                      radius: 5,
                      color: lineColor,
                      strokeWidth: 2,
                      strokeColor: Colors.white,
                    );
                  },
                ),
              );
            }).toList();
          },
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.28,
            color: lineColor,
            barWidth: 3,
            isStrokeCapRound: true,
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  lineColor.withValues(alpha: 0.28),
                  lineColor.withValues(alpha: 0.04),
                ],
              ),
            ),
            dotData: FlDotData(
              show: true,
              checkToShowDot: (spot, barData) {
                final index = spot.x.round();
                if (index < 0 || index >= pontos.length) {
                  return false;
                }
                return pontos[index].temMovimentacao;
              },
              getDotPainter: (spot, percent, bar, index) {
                return FlDotCirclePainter(
                  radius: 3.6,
                  color: lineColor,
                  strokeWidth: 1.8,
                  strokeColor: theme.colorScheme.surface,
                );
              },
            ),
          ),
        ],
      ),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
    );
  }

  static double _calcularIntervaloHorizontal(double minY, double maxY) {
    final range = (maxY - minY).abs();
    if (range <= 80) {
      return 20;
    }
    if (range <= 400) {
      return 100;
    }
    if (range <= 1500) {
      return 250;
    }
    return range / 4;
  }

  static double _calcularIntervaloRotuloX(int totalPontos) {
    if (totalPontos <= 8) {
      return 1;
    }
    if (totalPontos <= 16) {
      return 2;
    }
    return 5;
  }

  static String _formatarDataCurta(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    return '$dia/$mes';
  }

  static String _formatarDataCompleta(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    return '$dia/$mes/${data.year}';
  }

  static String _formatarMoeda(double valor) {
    final sinal = valor < 0 ? '-' : '';
    final absoluto = valor.abs();
    final inteiro = absoluto.truncate();
    final centavos = ((absoluto - inteiro) * 100).round().toString().padLeft(2, '0');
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

    return '${sinal}R\$ ${grupos.reversed.join('.')},$centavos';
  }

  static String _formatarMoedaCompacta(double valor) {
    if (valor.abs() >= 1000000) {
      return 'R\$ ${(valor / 1000000).toStringAsFixed(1).replaceAll('.', ',')} mi';
    }
    if (valor.abs() >= 1000) {
      return 'R\$ ${(valor / 1000).toStringAsFixed(1).replaceAll('.', ',')} mil';
    }
    return 'R\$ ${valor.toStringAsFixed(0).replaceAll('.', ',')}';
  }
}