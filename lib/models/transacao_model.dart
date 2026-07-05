class TransacaoModel {
  final int? id;
  final String descricao;
  final double valor;
  final String data;
  final int categoriaId;
  final String tipo;
  final String origem;
  final bool pago;
  final bool recorrente;

  const TransacaoModel({
    this.id,
    required this.descricao,
    required this.valor,
    required this.data,
    required this.categoriaId,
    required this.tipo,
    this.origem = 'manual',
    this.pago = false,
    this.recorrente = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'descricao': descricao,
      'valor': valor,
      'data': data,
      'categoriaId': categoriaId,
      'tipo': tipo,
      'origem': origem,
      'pago': pago ? 1 : 0,
      'recorrente': recorrente ? 1 : 0,
    };
  }

  factory TransacaoModel.fromMap(Map<String, dynamic> map) {
    return TransacaoModel(
      id: map['id'] as int?,
      descricao: map['descricao'] as String,
      valor: (map['valor'] as num).toDouble(),
      data: map['data'] as String,
      categoriaId: map['categoriaId'] as int,
      tipo: map['tipo'] as String,
      origem: map['origem'] as String? ?? 'manual',
      pago: (map['pago'] as int? ?? 0) == 1,
      recorrente: (map['recorrente'] as int? ?? 0) == 1,
    );
  }

  TransacaoModel copyWith({
    int? id,
    String? descricao,
    double? valor,
    String? data,
    int? categoriaId,
    String? tipo,
    String? origem,
    bool? pago,
    bool? recorrente,
  }) {
    return TransacaoModel(
      id: id ?? this.id,
      descricao: descricao ?? this.descricao,
      valor: valor ?? this.valor,
      data: data ?? this.data,
      categoriaId: categoriaId ?? this.categoriaId,
      tipo: tipo ?? this.tipo,
      origem: origem ?? this.origem,
      pago: pago ?? this.pago,
      recorrente: recorrente ?? this.recorrente,
    );
  }
}
