class RecorrenciaModel {
  final int? id;
  final String descricao;
  final double valor;
  final int categoriaId;
  final String tipo;
  final String formaPagamento;
  final int? cartaoCreditoId;
  final int? foodCardId;
  final int dia;
  final bool ativa;
  final String dataPrimeiraExecucao;
  final String proximaExecucao;
  final String criadoEm;

  const RecorrenciaModel({
    this.id,
    required this.descricao,
    required this.valor,
    required this.categoriaId,
    required this.tipo,
    this.formaPagamento = 'pix',
    this.cartaoCreditoId,
    this.foodCardId,
    required this.dia,
    this.ativa = true,
    required this.dataPrimeiraExecucao,
    required this.proximaExecucao,
    required this.criadoEm,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'descricao': descricao,
      'valor': valor,
      'categoriaId': categoriaId,
      'tipo': tipo,
      'formaPagamento': formaPagamento,
      'cartaoCreditoId': cartaoCreditoId,
      'foodCardId': foodCardId,
      'dia': dia,
      'ativa': ativa ? 1 : 0,
      'ativo': ativa ? 1 : 0,
      'dataPrimeiraExecucao': dataPrimeiraExecucao,
      'proximaExecucao': proximaExecucao,
      'criadoEm': criadoEm,
    };
  }

  factory RecorrenciaModel.fromMap(Map<String, dynamic> map) {
    return RecorrenciaModel(
      id: map['id'] as int?,
      descricao: map['descricao'] as String,
      valor: (map['valor'] as num).toDouble(),
      categoriaId: map['categoriaId'] as int,
      tipo: map['tipo'] as String,
      formaPagamento: (map['formaPagamento'] as String?) ?? 'pix',
      cartaoCreditoId: map['cartaoCreditoId'] as int?,
      foodCardId: map['foodCardId'] as int?,
      dia: (map['dia'] as int?) ?? 1,
      ativa: ((map['ativa'] as int?) ?? (map['ativo'] as int?) ?? 1) == 1,
      dataPrimeiraExecucao:
          map['dataPrimeiraExecucao'] as String? ?? map['criadoEm'] as String? ?? '',
      proximaExecucao:
          map['proximaExecucao'] as String? ?? map['dataPrimeiraExecucao'] as String? ?? '',
      criadoEm: map['criadoEm'] as String? ?? '',
    );
  }

  RecorrenciaModel copyWith({
    int? id,
    String? descricao,
    double? valor,
    int? categoriaId,
    String? tipo,
    String? formaPagamento,
    int? cartaoCreditoId,
    int? foodCardId,
    int? dia,
    bool? ativa,
    String? dataPrimeiraExecucao,
    String? proximaExecucao,
    String? criadoEm,
  }) {
    return RecorrenciaModel(
      id: id ?? this.id,
      descricao: descricao ?? this.descricao,
      valor: valor ?? this.valor,
      categoriaId: categoriaId ?? this.categoriaId,
      tipo: tipo ?? this.tipo,
      formaPagamento: formaPagamento ?? this.formaPagamento,
      cartaoCreditoId: cartaoCreditoId ?? this.cartaoCreditoId,
      foodCardId: foodCardId ?? this.foodCardId,
      dia: dia ?? this.dia,
      ativa: ativa ?? this.ativa,
      dataPrimeiraExecucao: dataPrimeiraExecucao ?? this.dataPrimeiraExecucao,
      proximaExecucao: proximaExecucao ?? this.proximaExecucao,
      criadoEm: criadoEm ?? this.criadoEm,
    );
  }
}
