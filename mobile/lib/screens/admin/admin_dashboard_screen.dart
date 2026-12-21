import 'package:flutter/material.dart';

import '../../models/admin_stats_model.dart';
import '../../navigation/app_routes.dart';
import '../../services/api_exception.dart';
import '../../state/auth_controller.dart';

class AdminDashboardScreen extends StatefulWidget {
  final AuthController authController;
  final VoidCallback onOpenPendingFoods;
  final VoidCallback onOpenAllFoods;
  final VoidCallback onOpenUsers;
  final VoidCallback onCreateUser;
  final VoidCallback onCreateFood;

  const AdminDashboardScreen({
    super.key,
    required this.authController,
    required this.onOpenPendingFoods,
    required this.onOpenAllFoods,
    required this.onOpenUsers,
    required this.onCreateUser,
    required this.onCreateFood,
  });

  @override
  State<AdminDashboardScreen> createState() => AdminDashboardScreenState();
}

class AdminDashboardScreenState extends State<AdminDashboardScreen> {
  AdminStats? _stats;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    loadStats();
  }

  Future<void> loadStats() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final stats = await widget.authController.api.getAdminStats();
      if (!mounted) return;
      setState(() => _stats = stats);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isUnauthorized) {
        await widget.authController.logout();
        if (!mounted) return;
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.login,
          (_) => false,
        );
        return;
      }
      setState(() => _error = e.message);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _stats == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _stats == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: Colors.red.shade400),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: loadStats,
                icon: const Icon(Icons.refresh),
                label: const Text('Tekrar Dene'),
              ),
            ],
          ),
        ),
      );
    }

    final stats = _stats!;
    final adminName = widget.authController.currentUser?.fullName ?? 'Yönetici';

    return RefreshIndicator(
      onRefresh: loadStats,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Colors.green.shade800,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 26,
                    backgroundColor: Colors.white24,
                    child: Icon(
                      Icons.admin_panel_settings,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hoş geldin, $adminName',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'CaloriTrack sistem özeti ve yönetim kontrol paneli',
                          style: TextStyle(
                            color: Colors.green.shade100,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // İstatistik Grid'i
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.35,
            children: [
              _StatCard(
                title: 'Toplam Kullanıcı',
                value: '${stats.totalUsers}',
                icon: Icons.people_outline,
                color: Colors.blue,
                onTap: widget.onOpenUsers,
              ),
              _StatCard(
                title: 'Toplam Besin',
                value: '${stats.totalFoods}',
                icon: Icons.restaurant_outlined,
                color: Colors.green,
                onTap: widget.onOpenAllFoods,
              ),
              _StatCard(
                title: 'Onaylı Besin',
                value: '${stats.verifiedFoods}',
                icon: Icons.verified_outlined,
                color: Colors.teal,
                onTap: widget.onOpenAllFoods,
              ),
              _StatCard(
                title: 'Onay Bekleyen',
                value: '${stats.pendingFoods}',
                icon: Icons.pending_actions_outlined,
                color: Colors.orange,
                onTap: widget.onOpenPendingFoods,
              ),
            ],
          ),
          const SizedBox(height: 12),

          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.purple.shade50,
                child: Icon(
                  Icons.today_outlined,
                  color: Colors.purple.shade700,
                ),
              ),
              title: const Text(
                'Bugünkü Öğün Kayıtları',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text('Tüm kullanıcıların bugünkü toplam girişi'),
              trailing: Text(
                '${stats.todayMealLogs}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),

          const Text(
            'Hızlı İşlemler',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_add_alt_1,
                      color: Colors.indigo),
                  title: const Text('Yeni Kullanıcı / Admin Ekle'),
                  subtitle: const Text(
                    'Veritabanına doğrudan yeni hesap oluştur',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: widget.onCreateUser,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.add_box_outlined,
                      color: Colors.teal),
                  title: const Text('Kataloğa Yeni Besin Ekle'),
                  subtitle: const Text(
                    'Onaylı yeni besin ve makro değerleri tanımla',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: widget.onCreateFood,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.fact_check_outlined,
                      color: Colors.orange),
                  title: const Text('Onay Bekleyen Besinleri İncele'),
                  subtitle: Text('${stats.pendingFoods} besin onay bekliyor'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: widget.onOpenPendingFoods,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.manage_accounts_outlined,
                      color: Colors.blue),
                  title: const Text('Kullanıcıları ve Rolleri Yönet'),
                  subtitle: Text('${stats.totalUsers} kayıtlı hesap'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: widget.onOpenUsers,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.fastfood_outlined,
                      color: Colors.green),
                  title: const Text('Besin Kataloğunu Düzenle'),
                  subtitle: Text('${stats.totalFoods} toplam besin kaydı'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: widget.onOpenAllFoods,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: color.withValues(alpha: 0.12),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  Icon(Icons.arrow_forward_ios,
                      size: 13, color: Colors.grey.shade400),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
