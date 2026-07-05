class CategoriaModel {
  final int? id;
  final String nome;
  final int icone;
  final int cor;
  final String tipo;
  final bool isPadrao;

  const CategoriaModel({
    this.id,
    required this.nome,
    required this.icone,
    required this.cor,
    required this.tipo,
    this.isPadrao = false,
  });

  /// Converte o objeto para Map (SQLite)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'icone': icone,
      'cor': cor,
      'tipo': tipo,
      'isPadrao': isPadrao ? 1 : 0,
    };
  }

  /// Cria um objeto a partir de um Map (SQLite)
  factory CategoriaModel.fromMap(Map<String, dynamic> map) {
    return CategoriaModel(
      id: map['id'] as int?,
      nome: map['nome'] as String,
      icone: map['icone'] as int,
      cor: map['cor'] as int,
      tipo: map['tipo'] as String,
      isPadrao: (map['isPadrao'] as int? ?? 0) == 1,
    );
  }

  /// Cria uma cópia alterando apenas os campos desejados
  CategoriaModel copyWith({
    int? id,
    String? nome,
    int? icone,
    int? cor,
    String? tipo,
    bool? isPadrao,
  }) {
    return CategoriaModel(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      icone: icone ?? this.icone,
      cor: cor ?? this.cor,
      tipo: tipo ?? this.tipo,
      isPadrao: isPadrao ?? this.isPadrao,
    );
  }

  @override
  String toString() {
    return 'CategoriaModel(id: $id, nome: $nome, icone: $icone, cor: $cor, tipo: $tipo)';
  }
}
