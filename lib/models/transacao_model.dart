class TransacaoModel {
  final int? id;
  final String descricao;
  final double valor;
  final String data;
  final int categoriaId;
  final String tipo;
  final String formaPagamento;
  final int? cartaoCreditoId;
  final int? foodCardId;
  final int quantidadeParcelas;
  final String origem;
  final bool pago;
  final bool recorrente;
  final bool lancado;  // 🆕 Marca se já foi lançado automaticamente

  const TransacaoModel({
    this.id,
    required this.descricao,
    required this.valor,
    required this.data,
    required this.categoriaId,
    required this.tipo,
    this.formaPagamento = 'pix',
    this.cartaoCreditoId,
    this.foodCardId,
    this.quantidadeParcelas = 1,
    this.origem = 'manual',
    this.pago = false,
    this.recorrente = false,
    this.lancado = false,  // 🆕
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'descricao': descricao,
      'valor': valor,
      'data': data,
      'categoriaId': categoriaId,
      'tipo': tipo,
      'formaPagamento': formaPagamento,
      'cartaoCreditoId': cartaoCreditoId,
      'foodCardId': foodCardId,
      'quantidadeParcelas': quantidadeParcelas,
      'origem': origem,
      'pago': pago ? 1 : 0,
      'recorrente': recorrente ? 1 : 0,
      'lancado': lancado ? 1 : 0,  // 🆕
    };
  }

  factory TransacaoModel.fromMap(Map<String, dynamic> map) {
    // 🆕 Busca o valor do campo lancado (se não existir, padrão 0)
    final lancadoValue = map['lancado'] as int? ?? 0;
    
    return TransacaoModel(
      id: map['id'] as int?,
      descricao: map['descricao'] as String,
      valor: (map['valor'] as num).toDouble(),
      data: map['data'] as String,
      categoriaId: map['categoriaId'] as int,
      tipo: map['tipo'] as String,
      formaPagamento: (map['formaPagamento'] as String?) ?? 'pix',
      cartaoCreditoId: map['cartaoCreditoId'] as int?,
      foodCardId: map['foodCardId'] as int?,
      quantidadeParcelas: (map['quantidadeParcelas'] as int?) ?? 1,
      origem: map['origem'] as String? ?? 'manual',
      pago: (map['pago'] as int? ?? 0) == 1,
      recorrente: (map['recorrente'] as int? ?? 0) == 1,
      lancado: lancadoValue == 1,  // 🆕
    );
  }

  TransacaoModel copyWith({
    int? id,
    String? descricao,
    double? valor,
    String? data,
    int? categoriaId,
    String? tipo,
    String? formaPagamento,
    int? cartaoCreditoId,
    int? foodCardId,
    int? quantidadeParcelas,
    String? origem,
    bool? pago,
    bool? recorrente,
    bool? lancado,  // 🆕
  }) {
    return TransacaoModel(
      id: id ?? this.id,
      descricao: descricao ?? this.descricao,
      valor: valor ?? this.valor,
      data: data ?? this.data,
      categoriaId: categoriaId ?? this.categoriaId,
      tipo: tipo ?? this.tipo,
      formaPagamento: formaPagamento ?? this.formaPagamento,
      cartaoCreditoId: cartaoCreditoId ?? this.cartaoCreditoId,
      foodCardId: foodCardId ?? this.foodCardId,
      quantidadeParcelas: quantidadeParcelas ?? this.quantidadeParcelas,
      origem: origem ?? this.origem,
      pago: pago ?? this.pago,
      recorrente: recorrente ?? this.recorrente,
      lancado: lancado ?? this.lancado,  // 🆕
    );
  }
}
