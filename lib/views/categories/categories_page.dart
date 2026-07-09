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

  Widget _buildCategoriaCard(CategoriaModel categoria) {
    final color = Color(categoria.cor);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: color.withValues(alpha: 0.16),
              child: Icon(_iconData(categoria.icone), color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    categoria.nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _chipInfo(categoria.tipo, color),
                      _chipInfo('Cor personalizada', color.withValues(alpha: 0.85)),
                    ],
                  ),
                ],
              ),
            ),
            if (!categoria.isPadrao)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Editar',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => NovaCategoriaPage(categoria: categoria),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    tooltip: 'Excluir',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _confirmDelete(categoria),
                  ),
                ],
              ),
            if (categoria.isPadrao)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Padrão',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _chipInfo(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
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

          return Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFFE3F2FD),
                        const Color(0xFFF7FAFF),
                        Colors.white,
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Organização das categorias',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.blueGrey.shade600,
                        letterSpacing: 0.4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Categorias',
                      style: TextStyle(
                        fontSize: 30,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Visual consistente para gerenciar entradas e saidas com clareza.',
                      style: TextStyle(fontSize: 14, color: Colors.black54, height: 1.3),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: viewModel.categorias.isEmpty
                          ? Center(
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.86),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.black.withValues(alpha: 0.08),
                                  ),
                                ),
                                child: const Text(
                                  'Nenhuma categoria cadastrada.',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.only(bottom: 96),
                              itemCount: viewModel.categorias.length,
                              itemBuilder: (context, index) {
                                final CategoriaModel categoria = viewModel.categorias[index];
                                return _buildCategoriaCard(categoria);
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ],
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
    if (!mounted) return;

    await context.read<CategoriaViewModel>().excluirCategoria(categoria.id!);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Categoria "${categoria.nome}" excluída.')),
    );
  }
}
