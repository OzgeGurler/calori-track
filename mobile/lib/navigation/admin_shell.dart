import 'package:flutter/material.dart';

import '../screens/admin/admin_account_screen.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/admin/admin_foods_screen.dart';
import '../screens/admin/admin_users_screen.dart';
import '../state/auth_controller.dart';
import '../widgets/app_drawer.dart';

class AdminShell extends StatefulWidget {
  final AuthController authController;

  const AdminShell({super.key, required this.authController});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _selectedIndex = 0;
  final _statsKey = GlobalKey<AdminDashboardScreenState>();
  final _foodsKey = GlobalKey<AdminFoodsScreenState>();
  final _usersKey = GlobalKey<AdminUsersScreenState>();

  static const _titles = [
    'Admin Paneli',
    'Besin Yönetimi',
    'Kullanıcı Yönetimi',
    'Yönetici Hesabı',
  ];

  static const _drawerItems = [
    DrawerNavItem(
      icon: Icons.insights_outlined,
      label: 'Özet & İstatistikler',
      index: 0,
    ),
    DrawerNavItem(
      icon: Icons.fastfood_outlined,
      label: 'Besin Yönetimi',
      index: 1,
    ),
    DrawerNavItem(
      icon: Icons.people_outline,
      label: 'Kullanıcı Yönetimi',
      index: 2,
    ),
    DrawerNavItem(
      icon: Icons.admin_panel_settings_outlined,
      label: 'Yönetici Hesabı',
      index: 3,
    ),
  ];

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
    if (index == 0) {
      _statsKey.currentState?.loadStats();
    } else if (index == 1) {
      _foodsKey.currentState?.loadFoods();
    } else if (index == 2) {
      _usersKey.currentState?.loadUsers();
    }
  }

  void _refreshCurrentTab() {
    if (_selectedIndex == 0) {
      _statsKey.currentState?.loadStats();
    } else if (_selectedIndex == 1) {
      _foodsKey.currentState?.loadFoods();
    } else if (_selectedIndex == 2) {
      _usersKey.currentState?.loadUsers();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _titles[_selectedIndex],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (_selectedIndex != 3)
            IconButton(
              tooltip: 'Yenile',
              icon: const Icon(Icons.refresh),
              onPressed: _refreshCurrentTab,
            ),
        ],
      ),
      drawer: AppDrawer(
        authController: widget.authController,
        currentIndex: _selectedIndex,
        onSelectTab: _selectTab,
        items: _drawerItems,
        isAdminPanel: true,
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          AdminDashboardScreen(
            key: _statsKey,
            authController: widget.authController,
            onOpenPendingFoods: () {
              setState(() => _selectedIndex = 1);
              _foodsKey.currentState?.applyFilter(verified: false);
            },
            onOpenAllFoods: () {
              setState(() => _selectedIndex = 1);
              _foodsKey.currentState?.applyFilter(verified: null);
            },
            onOpenUsers: () => _selectTab(2),
            onCreateUser: () {
              setState(() => _selectedIndex = 2);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _usersKey.currentState?.openCreateUserDialog();
              });
            },
            onCreateFood: () {
              setState(() => _selectedIndex = 1);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _foodsKey.currentState?.openCreateFoodDialog();
              });
            },
          ),
          AdminFoodsScreen(
            key: _foodsKey,
            authController: widget.authController,
            onDataChanged: () => _statsKey.currentState?.loadStats(),
          ),
          AdminUsersScreen(
            key: _usersKey,
            authController: widget.authController,
            onDataChanged: () => _statsKey.currentState?.loadStats(),
          ),
          AdminAccountScreen(authController: widget.authController),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Özet',
          ),
          NavigationDestination(
            icon: Icon(Icons.fastfood_outlined),
            selectedIcon: Icon(Icons.fastfood),
            label: 'Besinler',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Kullanıcılar',
          ),
          NavigationDestination(
            icon: Icon(Icons.admin_panel_settings_outlined),
            selectedIcon: Icon(Icons.admin_panel_settings),
            label: 'Hesap',
          ),
        ],
      ),
    );
  }
}
