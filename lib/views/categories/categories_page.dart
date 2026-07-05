import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/categoria_model.dart';
import '../../viewmodels/categoria_viewmodel.dart';
import 'nova_categoria_page.dart';

class CategoriasPage extends StatefulWidget {
  const CategoriasPage({super.key});

  @override
  State<CategoriasPage> createState() => _CategoriasPageState();
}

class _CategoriasPageState extends State<CategoriasPage> {
  static const Map<int, IconData> _defaultIconDataMap = {
    0xe57a: IconData(0xe57a, fontFamily: 'MaterialIcons'),
    0xe531: IconData(0xe531, fontFamily: 'MaterialIcons'),
    0xe88a: IconData(0xe88a, fontFamily: 'MaterialIcons'),
    0xe3af: IconData(0xe3af, fontFamily: 'MaterialIcons'),
    0xe87d: IconData(0xe87d, fontFamily: 'MaterialIcons'),
    0xe338: IconData(0xe338, fontFamily: 'MaterialIcons'),
    0xe80c: IconData(0xe80c, fontFamily: 'MaterialIcons'),
    0xe91d: IconData(0xe91d, fontFamily: 'MaterialIcons'),
    0xe8d1: IconData(0xe8d1, fontFamily: 'MaterialIcons'),
    0xe3b7: IconData(0xe3b7, fontFamily: 'MaterialIcons'),
  };

  IconData _iconData(int codePoint) {
    return _defaultIconDataMap[codePoint] ??
        const IconData(0xe3b7, fontFamily: 'MaterialIcons');
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CategoriaViewModel>().carregarCategorias();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Categorias')),
      body: Consumer<CategoriaViewModel>(
        builder: (context, viewModel, child) {
          if (viewModel.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (viewModel.categorias.isEmpty) {
            return const Center(child: Text('Nenhuma categoria cadastrada.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 96),
            itemCount: viewModel.categorias.length,
            itemBuilder: (context, index) {
              final CategoriaModel categoria = viewModel.categorias[index];

              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: Color(categoria.cor),
                  child: Icon(_iconData(categoria.icone), color: Colors.white),
                ),
                title: Text(categoria.nome),
                subtitle: Text(categoria.tipo),
                trailing: categoria.isPadrao
                    ? null
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      NovaCategoriaPage(categoria: categoria),
                                ),
                              );
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete),
                            onPressed: () => _confirmDelete(categoria),
                          ),
                        ],
                      ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const NovaCategoriaPage()));
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _confirmDelete(CategoriaModel categoria) async {
    if (categoria.id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Confirmar exclusão'),
          content: const Text('Tem certeza que deseja excluir esta categoria?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    await context.read<CategoriaViewModel>().excluirCategoria(categoria.id!);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Categoria "${categoria.nome}" excluída.')),
    );
  }
}
