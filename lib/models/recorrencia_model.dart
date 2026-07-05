class RecorrenciaModel {
  final int? id;
  final String descricao;
  final double valor;
  final int categoriaId;
  final String tipo;
  final int dia;
  final bool ativo;
  final String? ultimaGeracao;
  final String criadoEm;

  const RecorrenciaModel({
    this.id,
    required this.descricao,
    required this.valor,
    required this.categoriaId,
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
      'valor': valor,
      'categoriaId': categoriaId,
      'tipo': tipo,
      'dia': dia,
      'ativo': ativo ? 1 : 0,
      'ultimaGeracao': ultimaGeracao,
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
      dia: map['dia'] as int,
      ativo: (map['ativo'] as int? ?? 1) == 1,
      ultimaGeracao: map['ultimaGeracao'] as String?,
      criadoEm: map['criadoEm'] as String? ?? '',
    );
  }

  RecorrenciaModel copyWith({
    int? id,
    String? descricao,
    double? valor,
    int? categoriaId,
    String? tipo,
    int? dia,
    bool? ativo,
    String? ultimaGeracao,
    String? criadoEm,
  }) {
    return RecorrenciaModel(
      id: id ?? this.id,
      descricao: descricao ?? this.descricao,
      valor: valor ?? this.valor,
      categoriaId: categoriaId ?? this.categoriaId,
      tipo: tipo ?? this.tipo,
      dia: dia ?? this.dia,
      ativo: ativo ?? this.ativo,
      ultimaGeracao: ultimaGeracao ?? this.ultimaGeracao,
      criadoEm: criadoEm ?? this.criadoEm,
    );
  }
}
