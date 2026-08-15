import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../categories/categories_page.dart';
import '../credit_cards/credit_cards_page.dart';
import '../food_cards/food_cards_page.dart';
import '../../viewmodels/dashboard_viewmodel.dart';
import '../../viewmodels/ai_assistant_viewmodel.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: ListView(
        children: [
          // Seção: Gerenciamento
          ListTile(
            leading: const Icon(Icons.category),
            title: const Text('Categorias'),
            subtitle: const Text('Gerenciar categorias de receitas e despesas'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CategoriasPage()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.credit_card),
            title: const Text('Cartoes de Credito'),
            subtitle: const Text('Gerenciar cartoes, limites e faturas'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreditCardsPage()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.restaurant),
            title: const Text('Vale Alimentacao'),
            subtitle: const Text('Gerenciar saldo e recargas recorrentes'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FoodCardsPage()),
              );
            },
          ),

          const Divider(height: 32, thickness: 1),

          // Seção: Dashboard
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Dashboard',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 8),

          Consumer<DashboardViewModel>(
            builder: (context, dashboardViewModel, child) {
              return SwitchListTile(
                title: const Text('Mostrar Cartao de Credito'),
                subtitle: const Text('Exibir card do cartão no dashboard'),
                value: dashboardViewModel.showCreditCard,
                onChanged: (value) {
                  dashboardViewModel.atualizarMostrarCartaoCredito(value);
                },
              );
            },
          ),

          Consumer<DashboardViewModel>(
            builder: (context, dashboardViewModel, child) {
              return SwitchListTile(
                title: const Text('Mostrar Vale Alimentacao'),
                subtitle: const Text('Exibir card do vale no dashboard'),
                value: dashboardViewModel.showFoodCard,
                onChanged: (value) {
                  dashboardViewModel.atualizarMostrarValeAlimentacao(value);
                },
              );
            },
          ),

          // 🆕 Opção para esconder/mostrar o SmartBalanceIndicator
          Consumer<DashboardViewModel>(
            builder: (context, dashboardViewModel, child) {
              return SwitchListTile(
                title: const Text('Mostrar Indicador Financeiro'),
                subtitle: const Text(
                  'Exibir o gráfico de potencial financeiro',
                ),
                value: dashboardViewModel.showSmartIndicator,
                onChanged: (value) {
                  dashboardViewModel.atualizarMostrarSmartIndicator(value);
                },
              );
            },
          ),

          Consumer<DashboardViewModel>(
            builder: (context, dashboardViewModel, child) {
              return SwitchListTile(
                title: const Text('Mostrar Card do Assistente IA'),
                subtitle: const Text(
                  'Exibir card da IA no carrossel do dashboard',
                ),
                value: dashboardViewModel.showAICard,
                onChanged: (value) {
                  dashboardViewModel.atualizarMostrarAICard(value);
                },
              );
            },
          ),

          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Ordem dos cards do Dashboard',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
          Consumer<DashboardViewModel>(
            builder: (context, dashboardViewModel, child) {
              final order = dashboardViewModel.dashboardCardOrder;
              return Column(
                children: List.generate(order.length, (index) {
                  final id = order[index];
                  final canUp = index > 0;
                  final canDown = index < order.length - 1;
                  final isVisible = dashboardViewModel.cardEstaVisivel(id);
                  return ListTile(
                    leading: Icon(
                      isVisible ? Icons.drag_indicator : Icons.visibility_off,
                    ),
                    title: Text(dashboardViewModel.nomeCard(id)),
                    subtitle: Text(
                      isVisible
                          ? 'Visível no dashboard'
                          : 'Oculto no dashboard',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Mover para cima',
                          onPressed: canUp
                              ? () => dashboardViewModel.moverCardParaCima(id)
                              : null,
                          icon: const Icon(Icons.keyboard_arrow_up),
                        ),
                        IconButton(
                          tooltip: 'Mover para baixo',
                          onPressed: canDown
                              ? () => dashboardViewModel.moverCardParaBaixo(id)
                              : null,
                          icon: const Icon(Icons.keyboard_arrow_down),
                        ),
                      ],
                    ),
                  );
                }),
              );
            },
          ),

          const Divider(height: 32, thickness: 1),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Assistente IA',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 8),

          Consumer<AIAssistantViewModel>(
            builder: (context, aiViewModel, child) {
              return SwitchListTile(
                title: const Text('Ativar Chat Online'),
                subtitle: const Text(
                  'Quando ativado, tenta usar internet para respostas mais avançadas; se falhar, usa modo local.',
                ),
                value: aiViewModel.onlineEnabled,
                onChanged: (value) {
                  aiViewModel.setOnlineEnabled(value);
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
