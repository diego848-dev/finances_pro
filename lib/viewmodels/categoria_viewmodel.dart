import 'package:flutter/material.dart';

import '../models/categoria_model.dart';
import '../repositories/categoria_repository.dart';

class CategoriaViewModel extends ChangeNotifier {
  final CategoriaRepository _repository = CategoriaRepository();

  List<CategoriaModel> _categorias = [];
  List<CategoriaModel> get categorias => _categorias;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  /// Carregar categorias do banco
  Future<void> carregarCategorias() async {
    _isLoading = true;
    notifyListeners();

    _categorias = await _repository.listar();

    debugPrint('[DEBUG ViewModel] Categorias carregadas: ${_categorias.length}');
    for (var cat in _categorias) {
      debugPrint('  [DEBUG] ${cat.nome} - tipo: ${cat.tipo}, isPadrao: ${cat.isPadrao}');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Adicionar categoria
  Future<void> adicionarCategoria(CategoriaModel categoria) async {
    await _repository.inserir(categoria);
    await carregarCategorias();
  }

  /// Atualizar categoria
  Future<void> atualizarCategoria(CategoriaModel categoria) async {
    await _repository.atualizar(categoria);
    await carregarCategorias();
  }

  /// Excluir categoria
  Future<void> excluirCategoria(int id) async {
    await _repository.excluir(id);
    await carregarCategorias();
  }

  /// Buscar categoria por ID (opcional para edição)
  CategoriaModel? getById(int id) {
    try {
      return _categorias.firstWhere((c) => c.id == id);
    } catch (e) {
      return null;
    }
  }
}
