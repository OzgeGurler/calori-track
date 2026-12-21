import 'package:flutter/material.dart';

import '../navigation/app_routes.dart';
import '../state/auth_controller.dart';

class DrawerNavItem {
  final IconData icon;
  final String label;
  final int index;

  const DrawerNavItem({
    required this.icon,
    required this.label,
    required this.index,
  });
}

class AppDrawer extends StatelessWidget {
  final AuthController authController;
  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final List<DrawerNavItem> items;
  final bool isAdminPanel;

  const AppDrawer({
    super.key,
    required this.authController,
    required this.currentIndex,
    required this.onSelectTab,
    required this.items,
    required this.isAdminPanel,
  });

  @override
  Widget build(BuildContext context) {
    final user = authController.currentUser;
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.6),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    child: Icon(
                      isAdminPanel
                          ? Icons.admin_panel_settings
                          : Icons.person_outline,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user?.fullName ?? 'Kullanıcı',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user?.email ?? '',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isAdminPanel
                          ? Colors.deepOrange.shade100
                          : Colors.green.shade100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isAdminPanel ? 'Yönetici (Admin)' : 'Kullanıcı',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isAdminPanel
                            ? Colors.deepOrange.shade900
                            : Colors.green.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  ...items.map((item) {
                    final selected = item.index == currentIndex;
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      selected: selected,
                      selectedTileColor:
                          colorScheme.primaryContainer.withValues(alpha: 0.55),
                      leading: Icon(item.icon),
                      title: Text(item.label),
                      onTap: () {
                        Navigator.pop(context);
                        onSelectTab(item.index);
                      },
                    );
                  }),
                  if (authController.isAdmin) ...[
                    const Divider(height: 24),
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      leading: Icon(
                        isAdminPanel
                            ? Icons.restaurant_menu
                            : Icons.admin_panel_settings_outlined,
                      ),
                      title: Text(
                        isAdminPanel
                            ? 'Kullanıcı Görünümüne Geç'
                            : 'Admin Paneline Dön',
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushReplacementNamed(
                          context,
                          isAdminPanel ? AppRoutes.userHome : AppRoutes.adminHome,
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: const Icon(Icons.logout, color: Colors.redAccent),
                title: const Text(
                  'Çıkış Yap',
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  await authController.logout();
                  if (context.mounted) {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      AppRoutes.login,
                      (_) => false,
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
