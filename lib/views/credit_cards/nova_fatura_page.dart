import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'novo_credit_card_page.dart';

import '../../models/credit_card_model.dart';
import '../../viewmodels/credit_card_viewmodel.dart';

class NovaFaturaPage extends StatefulWidget {
  const NovaFaturaPage({super.key});

  @override
  State<NovaFaturaPage> createState() => _NovaFaturaPageState();
}

class _NovaFaturaPageState extends State<NovaFaturaPage> {
  final _formKey = GlobalKey<FormState>();
  final _valorController = TextEditingController();

  int? _cartaoId;
  DateTime _competencia = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _vencimento = DateTime.now().add(const Duration(days: 10));

  // Formata valores monetários de forma amigável
  String _moeda(double value) {
    return 'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  // Nome do mês por extenso (já bem amigável! :)
  String _nomeMes(int mes) {
    const meses = [
      'Janeiro',
      'Fevereiro',
      'Março',
      'Abril',
      'Maio',
      'Junho',
      'Julho',
      'Agosto',
      'Setembro',
      'Outubro',
      'Novembro',
      'Dezembro',
    ];
    return meses[mes - 1];
  }

  String _competenciaLabel() {
    return '${_nomeMes(_competencia.month)} de ${_competencia.year}';
  }

  // ---------- AÇÕES ----------
  Future<void> _selecionarCompetencia() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _competencia,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: '📅 Qual mês a fatura representa?',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (picked == null) return;
    setState(() {
      _competencia = DateTime(picked.year, picked.month);
    });
  }

  Future<void> _selecionarVencimento() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _vencimento,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: '🗓️ Escolha a data de vencimento',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (picked == null) return;
    setState(() => _vencimento = picked);
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_cartaoId == null) {
      // Mensagem mais amigável
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('😉 Escolha um cartão antes de criar a fatura.'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final valor =
        double.tryParse(_valorController.text.replaceAll(',', '.')) ?? 0;

    try {
      await context.read<CreditCardViewModel>().criarFatura(
        cartaoId: _cartaoId!,
        competencia:
            '${_competencia.year}-${_competencia.month.toString().padLeft(2, '0')}',
        vencimento: _vencimento,
        valorInicial: valor,
      );

      if (!mounted) return;

      // Diálogo de sucesso mais acolhedor
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('🎉 Tudo pronto!'),
          content: Text(
            'A fatura de ${_competenciaLabel()} foi criada.\n\n'
            'Agora você pode adicionar as compras do cartão.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              },
              child: const Text('Voltar'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              },
              child: const Text('Adicionar compras'),
            ),
          ],
        ),
      );
    } on StateError catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ ${e.message}'),
          backgroundColor: Colors.red.shade400,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  void dispose() {
    _valorController.dispose();
    super.dispose();
  }

  // ---------- INTERFACE ----------
  @override
  Widget build(BuildContext context) {
    final cards = context.watch<CreditCardViewModel>().cards;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nova Fatura ✨'),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            tooltip: 'Como funciona?',
            onPressed: _mostrarAjuda,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Mensagem de boas-vindas
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.blue.shade50,
                      Colors.blue.shade100,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.lightbulb,
                          color: Colors.amber, size: 28),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Vamos organizar seus gastos! 😊\n'
                        'Primeiro, escolha o cartão e o mês.',
                        style: TextStyle(
                          color: Colors.blue.shade800,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // 1. CARTÃO
              _buildSecaoTitulo('1', 'Escolha o cartão 💳'),
              const SizedBox(height: 8),

              if (cards.isEmpty)
                _buildCardVazio()
              else
                ...cards.map((card) => _buildCardCartao(card)),

              const SizedBox(height: 28),

              // 2. MÊS DA FATURA
              _buildSecaoTitulo('2', 'Mês da fatura 🗓️'),
              const SizedBox(height: 8),

              _buildCardData(
                icone: Icons.calendar_month,
                cor: Colors.deepOrange,
                titulo: 'Mês de referência',
                valor: _competenciaLabel(),
                ajuda: 'Toque para alterar',
                onTap: _selecionarCompetencia,
              ),

              const SizedBox(height: 28),

              // 3. VENCIMENTO
              _buildSecaoTitulo('3', 'Data de vencimento ⏰'),
              const SizedBox(height: 8),

              _buildCardData(
                icone: Icons.event,
                cor: Colors.purple,
                titulo: 'Vencimento',
                valor:
                    '${_vencimento.day.toString().padLeft(2, '0')}/'
                    '${_vencimento.month.toString().padLeft(2, '0')}/'
                    '${_vencimento.year}',
                ajuda: 'Último dia para pagar sem juros',
                onTap: _selecionarVencimento,
              ),

              const SizedBox(height: 28),

              // 4. VALOR INICIAL
              _buildSecaoTitulo('4', 'Compras já feitas (opcional) 🛒'),
              const SizedBox(height: 8),

              TextFormField(
                controller: _valorController,
                keyboardType: const TextInputType.numberWithOptions(
                    decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9,\.]')),
                ],
                decoration: InputDecoration(
                  labelText: 'Quanto já gastou neste mês?',
                  hintText: 'Ex: 450,00',
                  prefixText: 'R\$ ',
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        const BorderSide(color: Colors.blue, width: 2),
                  ),
                  helperText: 'Some todas as compras do mês',
                  helperStyle: TextStyle(
                      color: Colors.grey.shade600, fontSize: 12),
                ),
              ),

              const SizedBox(height: 12),

              // Exemplo mais visual e amigável
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.shade100),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: Colors.amber, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Exemplo:',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '🛒 Supermercado: R\$ 450,00\n'
                            '⛽ Gasolina: R\$ 200,00\n'
                            'Total: R\$ 650,00',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 36),

              // Botão criar com animação suave (opcional)
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _salvar,
                  icon: const Icon(Icons.check_circle_outline, size: 22),
                  label: const Text(
                    'Criar Fatura',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 3,
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- WIDGETS AUXILIARES (mais amigáveis) ----------

  Widget _buildSecaoTitulo(String numero, String titulo) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          // Círculo com número e sombra suave
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Colors.blue.shade600,
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withValues(alpha: 0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: Text(
                numero,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // Cartão vazio mais empático
  Widget _buildCardVazio() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Image.asset(
              'assets/images/no_card.png', // Ilustração opcional
              height: 80,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.credit_card_off, size: 64, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            const Text(
              'Nenhum cartão ainda 😕',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Cadastre um cartão de crédito para criar faturas.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NovoCreditCardPage()),
                );
              },
              icon: const Icon(Icons.add_circle_outline, size: 20),
              label: const Text('Cadastrar Cartão'),
              style: OutlinedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Cartão selecionável com visual mais moderno e feedback
  Widget _buildCardCartao(CreditCardModel card) {
    final isSelected = _cartaoId == card.id;
    final limiteDisponivel = card.limiteTotal - card.limiteUtilizado;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _cartaoId = card.id),
          borderRadius: BorderRadius.circular(14),
          splashColor: Colors.blue.withValues(alpha: 0.1),
          child: Container(
            decoration: BoxDecoration(
              color: isSelected ? Colors.blue.shade50 : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? Colors.blue : Colors.grey.shade300,
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: Colors.blue.withValues(alpha: 0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      )
                    ]
                  : [],
            ),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Ícone do cartão com cor personalizada
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Color(int.parse(card.cor.replaceAll('#', '0xFF'))),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.credit_card,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        card.nome,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${card.banco} · Limite disponível: ${_moeda(limiteDisponivel)}',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  const Icon(Icons.check_circle, color: Colors.blue, size: 26),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Cartão genérico para escolha de dados (com ícone e toque)
  Widget _buildCardData({
    required IconData icone,
    required Color cor,
    required String titulo,
    required String valor,
    required String ajuda,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        splashColor: cor.withValues(alpha: 0.1),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withValues(alpha: 0.05),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: cor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icone, color: cor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      valor,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ajuda,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.edit_calendar, color: cor.withValues(alpha: 0.6), size: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- AJUDA (mais bonita e amigável) ----------
  void _mostrarAjuda() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.menu_book, color: Colors.blue, size: 24),
                  const SizedBox(width: 8),
                  const Text(
                    'Guia rápido',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close)),
                ],
              ),
              const SizedBox(height: 16),
              _passoAjuda('1', 'Escolha o cartão',
                  'Toque no cartão que deseja gerenciar.'),
              _passoAjuda('2', 'Defina o mês',
                  'A fatura representa os gastos de um mês específico.'),
              _passoAjuda('3', 'Data de vencimento',
                  'É o dia limite para pagar sem juros.'),
              _passoAjuda('4', 'Compras iniciais (opcional)',
                  'Some os valores que já gastou no mês.'),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.green.shade100),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.tips_and_updates,
                        color: Colors.green, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Após criar a fatura, você poderá adicionar cada compra na tela de transações!',
                        style: TextStyle(
                            fontSize: 13,
                            color: Colors.green.shade800,
                            fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _passoAjuda(String numero, String titulo, String descricao) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: Colors.blue.shade100,
            child: Text(
              numero,
              style: TextStyle(
                color: Colors.blue.shade800,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  descricao,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
