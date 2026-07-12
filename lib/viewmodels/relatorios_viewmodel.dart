import 'package:flutter/material.dart';

import '../models/categoria_model.dart';
import '../models/transacao_model.dart';
import '../repositories/transacao_repository.dart';
import 'categoria_viewmodel.dart';
import 'transacao_viewmodel.dart';

enum RelatorioPeriodo {
  dias7,
  dias15,
  dias30,
  esteMes,
  ultimos3Meses,
  ultimos6Meses,
  esteAno,
}

class SaldoEvolucaoPonto {
  const SaldoEvolucaoPonto({
    required this.data,
    required this.saldo,
    required this.temMovimentacao,
    required this.receitasDia,
    required this.despesasDia,
  });

  final DateTime data;
  final double saldo;
  final bool temMovimentacao;
  final double receitasDia;
  final double despesasDia;

  double get saldoFormatado => double.parse(saldo.toStringAsFixed(2));
}

class ResumoCategoriaRelatorio {
  const ResumoCategoriaRelatorio({
    required this.nomeCategoria,
    required this.cor,
    required this.totalGasto,
    required this.percentualSobreTotal,
  });

  final String nomeCategoria;
  final Color cor;
  final double totalGasto;
  final double percentualSobreTotal;

  double get totalGastoFormatado => double.parse(totalGasto.toStringAsFixed(2));
}

class RelatoriosViewModel extends ChangeNotifier {
  RelatoriosViewModel({TransacaoRepository? repository})
    : _repository = repository ?? TransacaoRepository();

  static const Map<RelatorioPeriodo, String> labelsPeriodo = {
    RelatorioPeriodo.dias7: '7 dias',
    RelatorioPeriodo.dias15: '15 dias',
    RelatorioPeriodo.dias30: '30 dias',
    RelatorioPeriodo.esteMes: 'Este mês',
    RelatorioPeriodo.ultimos3Meses: 'Últimos 3 meses',
    RelatorioPeriodo.ultimos6Meses: 'Últimos 6 meses',
    RelatorioPeriodo.esteAno: 'Este ano',
  };

  static const List<Color> _fallbackCategoryColors = [
    Color(0xFF1565C0),
    Color(0xFF00897B),
    Color(0xFFF4511E),
    Color(0xFF6A1B9A),
    Color(0xFFC0CA33),
    Color(0xFF5D4037),
    Color(0xFF3949AB),
    Color(0xFFEF6C00),
    Color(0xFFD32F2F),
    Color(0xFF2E7D32),
    Color(0xFFE65100),
    Color(0xFF4527A0),
  ];

  final TransacaoRepository _repository;

  final List<TransacaoModel> _todasTransacoes = [];
  final List<CategoriaModel> _categorias = [];
  final List<ResumoCategoriaRelatorio> _resumoCategorias = [];
  final List<SaldoEvolucaoPonto> _saldoEvolucao = [];
  final List<TransacaoModel> _ultimasTransacoes = [];

  TransacaoViewModel? _transacaoViewModel;
  CategoriaViewModel? _categoriaViewModel;

  bool _isLoading = false;
  bool _inicializado = false;
  bool _reloadPendente = false;
  int _animacaoVersion = 0;

  RelatorioPeriodo _periodoSelecionado = RelatorioPeriodo.dias30;

  bool get isLoading => _isLoading;
  bool get inicializado => _inicializado;
  RelatorioPeriodo get periodoSelecionado => _periodoSelecionado;
  List<ResumoCategoriaRelatorio> get resumoCategorias =>
      List.unmodifiable(_resumoCategorias);
  List<SaldoEvolucaoPonto> get saldoEvolucao =>
      List.unmodifiable(_saldoEvolucao);
  List<TransacaoModel> get ultimasTransacoes =>
      List.unmodifiable(_ultimasTransacoes);
  int get animacaoVersion => _animacaoVersion;

  double get totalReceitas => _somarPorTipo('Receita');
  double get totalDespesas => _somarPorTipo('Despesa');

  double get totalReceitasFormatado =>
      double.parse(totalReceitas.toStringAsFixed(2));
  double get totalDespesasFormatado =>
      double.parse(totalDespesas.toStringAsFixed(2));
  double get saldoFinal =>
      _saldoEvolucao.isEmpty ? 0.0 : _saldoEvolucao.last.saldo;
  double get saldoFinalFormatado => double.parse(saldoFinal.toStringAsFixed(2));

  String get filtroKey => '${_periodoSelecionado.name}|$_animacaoVersion';

  Color get corSaldoEvolucao {
    final saldoFinal = _saldoEvolucao.isEmpty ? 0.0 : _saldoEvolucao.last.saldo;
    if (saldoFinal > 0) {
      return const Color(0xFF16A34A);
    }
    if (saldoFinal < 0) {
      return const Color(0xFFDC2626);
    }
    return const Color(0xFFEAB308);
  }

  String get periodoLabel => labelsPeriodo[_periodoSelecionado] ?? '30 dias';

  // 🔥 Dados para gráficos
  List<String> get labelsGrafico {
    return _saldoEvolucao.map((ponto) {
      final dia = ponto.data.day.toString().padLeft(2, '0');
      final mes = ponto.data.month.toString().padLeft(2, '0');
      return '$dia/$mes';
    }).toList();
  }

  List<double> get valoresGrafico {
    return _saldoEvolucao.map((ponto) => ponto.saldoFormatado).toList();
  }

  List<double> get receitasGrafico {
    return _saldoEvolucao.map((ponto) => ponto.receitasDia).toList();
  }

  List<double> get despesasGrafico {
    return _saldoEvolucao.map((ponto) => ponto.despesasDia).toList();
  }

  // 🔥 Dados para gráfico de categorias
  List<String> get labelsCategorias {
    return _resumoCategorias.map((c) => c.nomeCategoria).toList();
  }

  List<double> get valoresCategorias {
    return _resumoCategorias.map((c) => c.totalGastoFormatado).toList();
  }

  List<Color> get coresCategorias {
    return _resumoCategorias.map((c) => c.cor).toList();
  }

  // 🔥 Dados para resumo
  String get totalReceitasFormat => 'R\$ ${totalReceitas.toStringAsFixed(2)}';
  String get totalDespesasFormat => 'R\$ ${totalDespesas.toStringAsFixed(2)}';
  String get saldoFinalFormat => 'R\$ ${saldoFinal.toStringAsFixed(2)}';

  Future<void> conectar({
    required TransacaoViewModel transacaoViewModel,
    required CategoriaViewModel categoriaViewModel,
  }) async {
    if (!identical(_transacaoViewModel, transacaoViewModel)) {
      _transacaoViewModel?.removeListener(_onDadosExternosAtualizados);
      _transacaoViewModel = transacaoViewModel;
      _transacaoViewModel?.addListener(_onDadosExternosAtualizados);
    }

    if (!identical(_categoriaViewModel, categoriaViewModel)) {
      _categoriaViewModel?.removeListener(_onDadosExternosAtualizados);
      _categoriaViewModel = categoriaViewModel;
      _categoriaViewModel?.addListener(_onDadosExternosAtualizados);
    }

    _categorias
      ..clear()
      ..addAll(categoriaViewModel.categorias);

    if (!_inicializado) {
      await carregarRelatorios();
      return;
    }

    _recalcularRelatorio();
  }

  Future<void> carregarRelatorios() async {
    if (_isLoading) {
      _reloadPendente = true;
      return;
    }

    _isLoading = true;
    notifyListeners();

    final transacoes = await _repository.listarTransacoes();
    _todasTransacoes
      ..clear()
      ..addAll(transacoes);

    _inicializado = true;
    _recalcularRelatorio(notify: false);
    _isLoading = false;
    notifyListeners();

    if (_reloadPendente) {
      _reloadPendente = false;
      await carregarRelatorios();
    }
  }

  void selecionarPeriodo(RelatorioPeriodo periodo) {
    if (_periodoSelecionado == periodo) {
      return;
    }

    _periodoSelecionado = periodo;
    _recalcularRelatorio();
  }

  @override
  void dispose() {
    _transacaoViewModel?.removeListener(_onDadosExternosAtualizados);
    _categoriaViewModel?.removeListener(_onDadosExternosAtualizados);
    super.dispose();
  }

  void _onDadosExternosAtualizados() {
    carregarRelatorios();
  }

  void _recalcularRelatorio({bool notify = true}) {
    final intervalo = _obterIntervaloSelecionado();
    final transacoesFiltradas =
        _todasTransacoes
            .where(
              (transacao) => _transacaoDentroDoIntervalo(transacao, intervalo),
            )
            .toList()
          ..sort((a, b) {
            final dataA = DateTime.tryParse(a.data) ?? DateTime(1970);
            final dataB = DateTime.tryParse(b.data) ?? DateTime(1970);
            final comparacao = dataA.compareTo(dataB);
            if (comparacao != 0) {
              return comparacao;
            }
            return (a.id ?? 0).compareTo(b.id ?? 0);
          });

    // 🔥 Últimas 10 transações
    _ultimasTransacoes
      ..clear()
      ..addAll(transacoesFiltradas.reversed.take(10).toList());

    _resumoCategorias
      ..clear()
      ..addAll(_agruparDespesasPorCategoria(transacoesFiltradas));

    _saldoEvolucao
      ..clear()
      ..addAll(_calcularSaldoEvolucao(transacoesFiltradas, intervalo));

    _animacaoVersion++;

    if (notify) {
      notifyListeners();
    }
  }

  List<ResumoCategoriaRelatorio> _agruparDespesasPorCategoria(
    Iterable<TransacaoModel> transacoes,
  ) {
    final Map<int, double> acumulado = {};

    for (final transacao in transacoes) {
      if (transacao.tipo != 'Despesa') continue;

      acumulado[transacao.categoriaId] =
          (acumulado[transacao.categoriaId] ?? 0) + transacao.valor;
    }

    final totalDespesas = acumulado.values.fold<double>(
      0,
      (soma, item) => soma + item,
    );

    final categoriaIds = acumulado.keys.toList(growable: false);

    final resumo = acumulado.entries.where((entry) => entry.value > 0).map((
      entry,
    ) {
      final index = categoriaIds.indexOf(entry.key);
      final categoria = _buscarCategoria(entry.key);
      final percentual = totalDespesas == 0
          ? 0.0
          : (entry.value / totalDespesas) * 100.0;

      return ResumoCategoriaRelatorio(
        nomeCategoria: categoria?.nome ?? 'Categoria removida',
        cor: categoria != null
            ? Color(categoria.cor)
            : _fallbackCategoryColors[index % _fallbackCategoryColors.length],
        totalGasto: entry.value,
        percentualSobreTotal: percentual,
      );
    }).toList()..sort((a, b) => b.totalGasto.compareTo(a.totalGasto));

    return resumo;
  }

  List<SaldoEvolucaoPonto> _calcularSaldoEvolucao(
    List<TransacaoModel> transacoes,
    DateTimeRange? intervalo,
  ) {
    if (intervalo == null) {
      return const [];
    }

    final inicio = _normalizarInicio(intervalo.start);
    final fim = _normalizarInicio(intervalo.end);
    final totaisPorDia = <DateTime, _SaldoDiario>{};

    for (final transacao in transacoes) {
      final data = DateTime.tryParse(transacao.data);
      if (data == null) {
        continue;
      }

      final dia = _normalizarInicio(data);
      final entry = totaisPorDia.putIfAbsent(dia, () => _SaldoDiario());

      if (transacao.tipo == 'Receita') {
        entry.receitas += transacao.valor;
      } else {
        entry.despesas += transacao.valor;
      }
    }

    final pontos = <SaldoEvolucaoPonto>[];
    double saldoAcumulado = 0;
    var cursor = inicio;

    while (!cursor.isAfter(fim)) {
      final saldoDia = totaisPorDia[cursor];
      final receitasDia = saldoDia?.receitas ?? 0;
      final despesasDia = saldoDia?.despesas ?? 0;
      final variacaoDia = receitasDia - despesasDia;
      saldoAcumulado += variacaoDia;

      pontos.add(
        SaldoEvolucaoPonto(
          data: cursor,
          saldo: saldoAcumulado,
          temMovimentacao: totaisPorDia.containsKey(cursor),
          receitasDia: receitasDia,
          despesasDia: despesasDia,
        ),
      );
      cursor = cursor.add(const Duration(days: 1));
    }

    return pontos;
  }

  CategoriaModel? _buscarCategoria(int categoriaId) {
    for (final categoria in _categorias) {
      if (categoria.id == categoriaId) {
        return categoria;
      }
    }
    return null;
  }

  DateTimeRange? _obterIntervaloSelecionado() {
    final agora = DateTime.now();

    switch (_periodoSelecionado) {
      case RelatorioPeriodo.dias7:
        return DateTimeRange(
          start: _normalizarInicio(agora.subtract(const Duration(days: 6))),
          end: _normalizarFim(agora),
        );
      case RelatorioPeriodo.dias15:
        return DateTimeRange(
          start: _normalizarInicio(agora.subtract(const Duration(days: 14))),
          end: _normalizarFim(agora),
        );
      case RelatorioPeriodo.dias30:
        return DateTimeRange(
          start: _normalizarInicio(agora.subtract(const Duration(days: 29))),
          end: _normalizarFim(agora),
        );
      case RelatorioPeriodo.esteMes:
        return DateTimeRange(
          start: DateTime(agora.year, agora.month, 1),
          end: _normalizarFim(agora),
        );
      case RelatorioPeriodo.ultimos3Meses:
        return DateTimeRange(
          start: _normalizarInicio(agora.subtract(const Duration(days: 90))),
          end: _normalizarFim(agora),
        );
      case RelatorioPeriodo.ultimos6Meses:
        return DateTimeRange(
          start: _normalizarInicio(agora.subtract(const Duration(days: 180))),
          end: _normalizarFim(agora),
        );
      case RelatorioPeriodo.esteAno:
        return DateTimeRange(
          start: DateTime(agora.year, 1, 1),
          end: _normalizarFim(agora),
        );
    }
  }

  bool _transacaoDentroDoIntervalo(
    TransacaoModel transacao,
    DateTimeRange? intervalo,
  ) {
    if (intervalo == null) {
      return true;
    }

    final data = DateTime.tryParse(transacao.data);
    if (data == null) return false;

    final dataNormalizada = DateTime(data.year, data.month, data.day, 12);
    final inicio = DateTime(
      intervalo.start.year,
      intervalo.start.month,
      intervalo.start.day,
      0,
      0,
      0,
    );
    final fim = DateTime(
      intervalo.end.year,
      intervalo.end.month,
      intervalo.end.day,
      23,
      59,
      59,
      999,
    );

    return !dataNormalizada.isBefore(inicio) && !dataNormalizada.isAfter(fim);
  }

  double _somarPorTipo(String tipo) {
    final intervalo = _obterIntervaloSelecionado();
    return _todasTransacoes
        .where((transacao) => transacao.tipo == tipo)
        .where((transacao) => _transacaoDentroDoIntervalo(transacao, intervalo))
        .fold<double>(0, (soma, transacao) => soma + transacao.valor);
  }

  DateTime _normalizarInicio(DateTime data) {
    return DateTime(data.year, data.month, data.day);
  }

  DateTime _normalizarFim(DateTime data) {
    return DateTime(data.year, data.month, data.day, 23, 59, 59, 999);
  }
}

class _SaldoDiario {
  double receitas = 0;
  double despesas = 0;
}
