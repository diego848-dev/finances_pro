class CategoriaModel {
  final int? id;
  final String nome;
  final int icone;
  final int cor;
  final String tipo;

  const CategoriaModel({
    this.id,
    required this.nome,
    required this.icone,
    required this.cor,
    required this.tipo,
  });

  /// Converte o objeto para Map (SQLite)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'icone': icone,
      'cor': cor,
      'tipo': tipo,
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
    );
  }

  /// Cria uma cópia alterando apenas os campos desejados
  CategoriaModel copyWith({
    int? id,
    String? nome,
    int? icone,
    int? cor,
    String? tipo,
  }) {
    return CategoriaModel(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      icone: icone ?? this.icone,
      cor: cor ?? this.cor,
      tipo: tipo ?? this.tipo,
    );
  }

  @override
  String toString() {
    return 'CategoriaModel(id: $id, nome: $nome, icone: $icone, cor: $cor, tipo: $tipo)';
  }
}