import 'package:flutter/material.dart';

import '../navigation/app_routes.dart';
import '../screens/user/food_search_screen.dart';
import '../screens/user/user_dashboard_screen.dart';
import '../screens/user/user_profile_screen.dart';
import '../screens/user/user_reports_screen.dart';
import '../state/auth_controller.dart';
import '../widgets/app_drawer.dart';

class UserShell extends StatefulWidget {
  final AuthController authController;

  const UserShell({super.key, required this.authController});

  @override
  State<UserShell> createState() => _UserShellState();
}

class _UserShellState extends State<UserShell> {
  int _selectedIndex = 0;
  final _dashboardKey = GlobalKey<UserDashboardScreenState>();
  final _reportsKey = GlobalKey<UserReportsScreenState>();

  static const _titles = [
    'Günlük Özet',
    'Besin Ara & Ekle',
    'Raporlar & Analiz',
    'Profil & Hedefler',
  ];

  static const _drawerItems = [
    DrawerNavItem(icon: Icons.dashboard_outlined, label: 'Günlük Özet', index: 0),
    DrawerNavItem(icon: Icons.add_circle_outline, label: 'Besin Ekle', index: 1),
    DrawerNavItem(
      icon: Icons.bar_chart_outlined,
      label: 'Raporlar & Analiz',
      index: 2,
    ),
    DrawerNavItem(icon: Icons.person_outline, label: 'Profil & Hedefler', index: 3),
  ];

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
    if (index == 0) {
      _dashboardKey.currentState?.loadDashboard();
    } else if (index == 2) {
      _reportsKey.currentState?.loadReports();
    }
  }

  void _refreshAllData() {
    _dashboardKey.currentState?.loadDashboard();
    _reportsKey.currentState?.loadReports();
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
          IconButton(
            tooltip: 'Bildirimler & Hatırlatıcılar',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.notifications);
            },
          ),
          if (_selectedIndex == 0 || _selectedIndex == 2)
            IconButton(
              tooltip: 'Yenile',
              icon: const Icon(Icons.refresh),
              onPressed: () {
                if (_selectedIndex == 0) {
                  _dashboardKey.currentState?.loadDashboard();
                } else {
                  _reportsKey.currentState?.loadReports();
                }
              },
            ),
        ],
      ),
      drawer: AppDrawer(
        authController: widget.authController,
        currentIndex: _selectedIndex,
        onSelectTab: _selectTab,
        items: _drawerItems,
        isAdminPanel: false,
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          UserDashboardScreen(
            key: _dashboardKey,
            authController: widget.authController,
            onOpenProfile: () => _selectTab(3),
          ),
          FoodSearchScreen(
            authController: widget.authController,
            embedded: true,
            onMealAdded: _refreshAllData,
          ),
          UserReportsScreen(
            key: _reportsKey,
            authController: widget.authController,
          ),
          UserProfileScreen(
            authController: widget.authController,
            onProfileUpdated: _refreshAllData,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Özet',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle),
            label: 'Besin Ekle',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Raporlar',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
