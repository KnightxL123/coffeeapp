import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'dashboard_page.dart';
import 'products_page.dart';
import 'orders_page.dart';
import 'users_page.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _selectedIndex = 0;

  final List<NavigationItem> _navItems = [
    NavigationItem(
      icon: Icons.dashboard,
      label: 'Dashboard',
    ),
    NavigationItem(
      icon: Icons.coffee,
      label: 'Products',
    ),
    NavigationItem(
      icon: Icons.receipt_long,
      label: 'Orders',
    ),
    NavigationItem(
      icon: Icons.people,
      label: 'Users',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final isWideScreen = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      appBar: AppBar(
        title: const Text('403Cafe Admin'),
        actions: [
          // User info
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.brown.shade200,
                  radius: 16,
                  child: Text(
                    (user?.email?[0] ?? 'A').toUpperCase(),
                    style: TextStyle(
                      color: Colors.brown.shade800,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  user?.email ?? 'Admin',
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
          // Logout button
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign Out',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Row(
        children: [
          // Sidebar
          if (isWideScreen)
            NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                setState(() => _selectedIndex = index);
              },
              extended: true,
              minExtendedWidth: 200,
              backgroundColor: const Color(0xFFFFF8F0),
              selectedIconTheme: IconThemeData(color: Colors.brown.shade700),
              selectedLabelTextStyle: TextStyle(
                color: Colors.brown.shade700,
                fontWeight: FontWeight.w600,
              ),
              unselectedIconTheme: IconThemeData(color: Colors.brown.shade400),
              unselectedLabelTextStyle: TextStyle(color: Colors.brown.shade400),
              destinations: _navItems
                  .map((item) => NavigationRailDestination(
                        icon: Icon(item.icon),
                        label: Text(item.label),
                      ))
                  .toList(),
            ),
          // Main content + footer
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    color: const Color(0xFFF5F0EB),
                    child: _buildContent(),
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  alignment: Alignment.centerRight,
                  child: Text(
                    '© 2025 Error403',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.brown.shade500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      // Bottom nav for mobile
      bottomNavigationBar: isWideScreen
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                setState(() => _selectedIndex = index);
              },
              backgroundColor: const Color(0xFFFFF8F0),
              destinations: _navItems
                  .map((item) => NavigationDestination(
                        icon: Icon(item.icon),
                        label: item.label,
                      ))
                  .toList(),
            ),
    );
  }

  Widget _buildContent() {
    switch (_selectedIndex) {
      case 0:
        return const DashboardPage();
      case 1:
        return const ProductsPage();
      case 2:
        return const OrdersPage();
      case 3:
        return const UsersPage();
      default:
        return const DashboardPage();
    }
  }

}

class NavigationItem {
  final IconData icon;
  final String label;

  NavigationItem({required this.icon, required this.label});
}
