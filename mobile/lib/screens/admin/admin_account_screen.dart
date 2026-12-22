import 'package:flutter/material.dart';

import '../../navigation/app_routes.dart';
import '../../state/auth_controller.dart';
import '../../widgets/change_password_dialog.dart';

class AdminAccountScreen extends StatelessWidget {
  final AuthController authController;

  const AdminAccountScreen({super.key, required this.authController});

  @override
  Widget build(BuildContext context) {
    final user = authController.currentUser;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.deepOrange.shade100,
                  child: Icon(
                    Icons.admin_panel_settings,
                    size: 30,
                    color: Colors.deepOrange.shade800,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName ?? 'Yönetici',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.email ?? '',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Rol: Yönetici (Admin)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.deepOrange.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.dns_outlined),
                title: const Text('Bağlı Backend API'),
                subtitle: Text(authController.baseUrl),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.lock_reset_outlined,
                  color: Colors.deepOrange,
                ),
                title: const Text('Yönetici Şifremi Değiştir'),
                subtitle: const Text(
                  'Mevcut yönetici şifrenizi güncelleyin',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showChangePasswordDialog(
                  context,
                  authController: authController,
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.restaurant_menu),
                title: const Text('Kullanıcı Görünümüne Geç'),
                subtitle: const Text(
                  'Kendi günlük kalori ve öğün takibinizi görüntüleyin',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pushReplacementNamed(context, AppRoutes.userHome);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.redAccent,
            side: const BorderSide(color: Colors.redAccent),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: () async {
            await authController.logout();
            if (context.mounted) {
              Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.login,
                (_) => false,
              );
            }
          },
          icon: const Icon(Icons.logout),
          label: const Text('Oturumu Kapat'),
        ),
      ],
    );
  }
}
