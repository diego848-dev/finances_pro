import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../categories/categories_page.dart';
import '../credit_cards/credit_cards_page.dart';
import '../food_cards/food_cards_page.dart';
import '../../viewmodels/dashboard_viewmodel.dart';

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
        ],
      ),
    );
  }
}
