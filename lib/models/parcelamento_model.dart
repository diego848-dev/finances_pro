class ParcelamentoModel {
  final int? id;
  final String descricao;
  final double valorParcela;
  final int totalParcelas;
  final int parcelaAtual;
  final int categoriaId;
  final String formaPagamento;
  final int? cartaoCreditoId;
  final String tipo;
  final int dia;
  final bool ativa;
  final bool encerrado;
  final String dataPrimeiraParcela;
  final String proximaParcela;
  final String criadoEm;

  const ParcelamentoModel({
    this.id,
    required this.descricao,
    required this.valorParcela,
    required this.totalParcelas,
    this.parcelaAtual = 0,
    required this.categoriaId,
    required this.formaPagamento,
    this.cartaoCreditoId,
    required this.tipo,
    required this.dia,
    this.ativa = true,
    this.encerrado = false,
    required this.dataPrimeiraParcela,
    required this.proximaParcela,
    required this.criadoEm,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'descricao': descricao,
      'valorParcela': valorParcela,
      'totalParcelas': totalParcelas,
      'quantidadeParcelas': totalParcelas,
      'parcelaAtual': parcelaAtual,
      'categoriaId': categoriaId,
      'formaPagamento': formaPagamento,
      'cartaoCreditoId': cartaoCreditoId,
      'tipo': tipo,
      'dia': dia,
      'ativa': ativa ? 1 : 0,
      'ativo': ativa ? 1 : 0,
      'encerrado': encerrado ? 1 : 0,
      'dataPrimeiraParcela': dataPrimeiraParcela,
      'proximaParcela': proximaParcela,
      'criadoEm': criadoEm,
    };
  }

  factory ParcelamentoModel.fromMap(Map<String, dynamic> map) {
    String normalizarFormaPagamento(String value) {
      final normalized = value.trim().toLowerCase();
      switch (normalized) {
        case 'pix':
          return 'pix';
        case 'credito':
        case 'crédito':
          return 'credito';
        case 'debito':
        case 'débito':
          return 'debito';
        case 'dinheiro':
          return 'dinheiro';
        case 'cartaoalimentacao':
        case 'cartao_alimentacao':
        case 'cartao-alimentacao':
        case 'cartao alimentacao':
        case 'cartaoalimentação':
          return 'cartaoAlimentacao';
        default:
          return 'pix';
      }
    }

    return ParcelamentoModel(
      id: map['id'] as int?,
      descricao: map['descricao'] as String,
      valorParcela: (map['valorParcela'] as num).toDouble(),
        totalParcelas:
          (map['totalParcelas'] as int?) ?? (map['quantidadeParcelas'] as int?) ?? 1,
        parcelaAtual: map['parcelaAtual'] as int? ?? 0,
      categoriaId: map['categoriaId'] as int,
      formaPagamento: normalizarFormaPagamento((map['formaPagamento'] as String?) ?? 'pix'),
      cartaoCreditoId: map['cartaoCreditoId'] as int?,
      tipo: map['tipo'] as String,
        dia: (map['dia'] as int?) ?? 1,
        ativa: ((map['ativa'] as int?) ?? (map['ativo'] as int?) ?? 1) == 1,
        encerrado: (map['encerrado'] as int? ?? 0) == 1,
        dataPrimeiraParcela:
          map['dataPrimeiraParcela'] as String? ?? map['criadoEm'] as String? ?? '',
        proximaParcela:
          map['proximaParcela'] as String? ?? map['dataPrimeiraParcela'] as String? ?? '',
      criadoEm: map['criadoEm'] as String? ?? '',
    );
  }

  ParcelamentoModel copyWith({
    int? id,
    String? descricao,
    double? valorParcela,
    int? totalParcelas,
    int? parcelaAtual,
    int? categoriaId,
    String? formaPagamento,
    int? cartaoCreditoId,
    String? tipo,
    int? dia,
    bool? ativa,
    bool? encerrado,
    String? dataPrimeiraParcela,
    String? proximaParcela,
    String? criadoEm,
  }) {
    return ParcelamentoModel(
      id: id ?? this.id,
      descricao: descricao ?? this.descricao,
      valorParcela: valorParcela ?? this.valorParcela,
      totalParcelas: totalParcelas ?? this.totalParcelas,
      parcelaAtual: parcelaAtual ?? this.parcelaAtual,
      categoriaId: categoriaId ?? this.categoriaId,
      formaPagamento: formaPagamento ?? this.formaPagamento,
      cartaoCreditoId: cartaoCreditoId ?? this.cartaoCreditoId,
      tipo: tipo ?? this.tipo,
      dia: dia ?? this.dia,
      ativa: ativa ?? this.ativa,
      encerrado: encerrado ?? this.encerrado,
      dataPrimeiraParcela: dataPrimeiraParcela ?? this.dataPrimeiraParcela,
      proximaParcela: proximaParcela ?? this.proximaParcela,
      criadoEm: criadoEm ?? this.criadoEm,
    );
  }
}
