class ParcelamentoModel {
  final int? id;
  final String descricao;
  final double valorParcela;
  final int quantidadeParcelas;
  final int parcelaAtual;
  final int categoriaId;
  final String formaPagamento;
  final String tipo;
  final int dia;
  final bool ativo;
  final String? ultimaGeracao;
  final String criadoEm;

  const ParcelamentoModel({
    this.id,
    required this.descricao,
    required this.valorParcela,
    required this.quantidadeParcelas,
    this.parcelaAtual = 1,
    required this.categoriaId,
    required this.formaPagamento,
    required this.tipo,
    required this.dia,
    this.ativo = true,
    this.ultimaGeracao,
    required this.criadoEm,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'descricao': descricao,
      'valorParcela': valorParcela,
      'quantidadeParcelas': quantidadeParcelas,
      'parcelaAtual': parcelaAtual,
      'categoriaId': categoriaId,
      'formaPagamento': formaPagamento,
      'tipo': tipo,
      'dia': dia,
      'ativo': ativo ? 1 : 0,
      'ultimaGeracao': ultimaGeracao,
      'criadoEm': criadoEm,
    };
  }

  factory ParcelamentoModel.fromMap(Map<String, dynamic> map) {
    return ParcelamentoModel(
      id: map['id'] as int?,
      descricao: map['descricao'] as String,
      valorParcela: (map['valorParcela'] as num).toDouble(),
      quantidadeParcelas: map['quantidadeParcelas'] as int,
      parcelaAtual: map['parcelaAtual'] as int? ?? 1,
      categoriaId: map['categoriaId'] as int,
      formaPagamento: map['formaPagamento'] as String,
      tipo: map['tipo'] as String,
      dia: map['dia'] as int,
      ativo: (map['ativo'] as int? ?? 1) == 1,
      ultimaGeracao: map['ultimaGeracao'] as String?,
      criadoEm: map['criadoEm'] as String? ?? '',
    );
  }

  ParcelamentoModel copyWith({
    int? id,
    String? descricao,
    double? valorParcela,
    int? quantidadeParcelas,
    int? parcelaAtual,
    int? categoriaId,
    String? formaPagamento,
    String? tipo,
    int? dia,
    bool? ativo,
    String? ultimaGeracao,
    String? criadoEm,
  }) {
    return ParcelamentoModel(
      id: id ?? this.id,
      descricao: descricao ?? this.descricao,
      valorParcela: valorParcela ?? this.valorParcela,
      quantidadeParcelas: quantidadeParcelas ?? this.quantidadeParcelas,
      parcelaAtual: parcelaAtual ?? this.parcelaAtual,
      categoriaId: categoriaId ?? this.categoriaId,
      formaPagamento: formaPagamento ?? this.formaPagamento,
      tipo: tipo ?? this.tipo,
      dia: dia ?? this.dia,
      ativo: ativo ?? this.ativo,
      ultimaGeracao: ultimaGeracao ?? this.ultimaGeracao,
      criadoEm: criadoEm ?? this.criadoEm,
    );
  }
}
