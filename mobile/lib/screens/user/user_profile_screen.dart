import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../navigation/app_routes.dart';
import '../../services/api_exception.dart';
import '../../state/auth_controller.dart';
import '../../widgets/change_password_dialog.dart';

class UserProfileScreen extends StatefulWidget {
  final AuthController authController;
  final VoidCallback? onProfileUpdated;

  const UserProfileScreen({
    super.key,
    required this.authController,
    this.onProfileUpdated,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();

  String _gender = 'female';
  String _activityLevel = 'moderate';
  String _goalType = 'maintain';
  bool _saving = false;
  bool _hydratedFromUser = false;
  ProfileUpdateResult? _lastResult;

  static const Map<String, String> _activityLabels = {
    'sedentary': 'Hareketsiz (Masa başı)',
    'light': 'Az Hareketli (Haftada 1-3 gün)',
    'moderate': 'Orta Hareketli (Haftada 3-5 gün)',
    'active': 'Aktif (Haftada 6-7 gün)',
    'very_active': 'Çok Aktif (Yoğun antrenman)',
  };

  static const Map<String, String> _goalLabels = {
    'lose': 'Kilo Ver (-500 kcal)',
    'maintain': 'Kilomu Koru (0 kcal)',
    'gain': 'Kilo Al (+300 kcal)',
  };

  @override
  void initState() {
    super.initState();
    _syncFieldsFromUser(widget.authController.currentUser);
    _refreshFromServer();
  }

  Future<void> _refreshFromServer() async {
    await widget.authController.refreshCurrentUser();
    if (!mounted) return;
    _syncFieldsFromUser(widget.authController.currentUser, force: true);
  }

  void _syncFieldsFromUser(UserModel? user, {bool force = false}) {
    if (user == null) return;
    if (_hydratedFromUser && !force) return;

    _ageController.text = (user.age ?? 25).toString();
    _heightController.text = _formatNumber(user.heightCm ?? 175);
    _weightController.text = _formatNumber(user.weightKg ?? 70);

    final nextGender =
        (user.gender == 'male' || user.gender == 'female') ? user.gender! : 'female';
    final nextActivity = _activityLabels.containsKey(user.activityLevel)
        ? user.activityLevel!
        : 'moderate';
    final nextGoal =
        _goalLabels.containsKey(user.goalType) ? user.goalType! : 'maintain';

    setState(() {
      _gender = nextGender;
      _activityLevel = nextActivity;
      _goalType = nextGoal;
      _hydratedFromUser = true;
    });
  }

  String _formatNumber(double value) {
    return value == value.roundToDouble()
        ? value.round().toString()
        : value.toStringAsFixed(1);
  }

  @override
  void dispose() {
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final payload = ProfileUpdatePayload(
        gender: _gender,
        age: int.parse(_ageController.text.trim()),
        heightCm:
            double.parse(_heightController.text.trim().replaceAll(',', '.')),
        weightKg:
            double.parse(_weightController.text.trim().replaceAll(',', '.')),
        activityLevel: _activityLevel,
        goalType: _goalType,
      );

      final result = await widget.authController.api.updateProfile(payload);
      widget.authController.applyProfileUpdate(result, payload: payload);
      await widget.authController.refreshCurrentUser();
      widget.onProfileUpdated?.call();

      if (!mounted) return;
      _syncFieldsFromUser(widget.authController.currentUser, force: true);
      setState(() => _lastResult = result);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profiliniz ve günlük hedefleriniz veritabanına kaydedildi.'),
        ),
      );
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  String _bmiCategory(double? bmi) {
    if (bmi == null) return 'Hesaplanmadı';
    if (bmi < 18.5) return 'Zayıf';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Fazla Kilolu';
    return 'Obez';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authController,
      builder: (context, _) {
        final user = widget.authController.currentUser;
        if (user == null) {
          return const Center(child: CircularProgressIndicator());
        }

        return RefreshIndicator(
          onRefresh: _refreshFromServer,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Kullanıcı Bilgisi ve Mevcut Hedefler
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: Colors.green.shade100,
                            child: Icon(
                              Icons.person,
                              size: 28,
                              color: Colors.green.shade800,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.fullName,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  user.email,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Chip(
                            label: Text(user.isAdmin ? 'Admin' : 'Kullanıcı'),
                            backgroundColor: user.isAdmin
                                ? Colors.deepOrange.shade100
                                : Colors.green.shade100,
                          ),
                        ],
                      ),
                      if (user.heightCm != null ||
                          user.weightKg != null ||
                          user.age != null) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            if (user.age != null)
                              Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text('Yaş: ${user.age}'),
                              ),
                            if (user.heightCm != null)
                              Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  'Boy: ${_formatNumber(user.heightCm!)} cm',
                                ),
                              ),
                            if (user.weightKg != null)
                              Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  'Kilo: ${_formatNumber(user.weightKg!)} kg',
                                ),
                              ),
                          ],
                        ),
                      ],
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _ProfileMetric(
                            label: 'VKİ',
                            value: user.bmi != null
                                ? user.bmi!.toStringAsFixed(1)
                                : '-',
                            sub: _bmiCategory(user.bmi),
                          ),
                          _ProfileMetric(
                            label: 'Günlük Hedef',
                            value: '${user.targetCalories.round()}',
                            sub: 'kcal',
                          ),
                          _ProfileMetric(
                            label: 'Makrolar',
                            value:
                                '${user.targetProtein.round()}/${user.targetCarbs.round()}/${user.targetFat.round()}',
                            sub: 'P / K / Y (g)',
                          ),
                        ],
                      ),
                      if (_lastResult != null) ...[
                        const Divider(height: 24),
                        Text(
                          'Son Hesaplama: BMR ${_lastResult!.bmr.round()} kcal • '
                          'TDEE ${_lastResult!.tdee.round()} kcal',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.green.shade800,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Fiziksel Bilgiler ve Hedef Formu
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Fiziksel Bilgiler & Hedef Hesapla',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Bilgilerinizi güncellediğinizde Mifflin-St Jeor formülüyle yeni kalori ve makro hedefleriniz veritabanına kaydedilir.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(
                              value: 'female',
                              label: Text('Kadın'),
                              icon: Icon(Icons.female),
                            ),
                            ButtonSegment(
                              value: 'male',
                              label: Text('Erkek'),
                              icon: Icon(Icons.male),
                            ),
                          ],
                          selected: {_gender},
                          onSelectionChanged: (selection) {
                            setState(() => _gender = selection.first);
                          },
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _ageController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Yaş',
                                ),
                                validator: (v) {
                                  final n = int.tryParse(v?.trim() ?? '');
                                  if (n == null || n <= 0 || n >= 130) {
                                    return '1-129';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: _heightController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Boy (cm)',
                                ),
                                validator: (v) {
                                  final n = double.tryParse(
                                    (v ?? '').trim().replaceAll(',', '.'),
                                  );
                                  if (n == null || n <= 50 || n >= 260) {
                                    return '51-259';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: _weightController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Kilo (kg)',
                                ),
                                validator: (v) {
                                  final n = double.tryParse(
                                    (v ?? '').trim().replaceAll(',', '.'),
                                  );
                                  if (n == null || n <= 20 || n >= 350) {
                                    return '21-349';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          key: ValueKey('activity_$_activityLevel'),
                          initialValue: _activityLevel,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Aktivite Düzeyi',
                            prefixIcon: Icon(Icons.directions_run),
                          ),
                          items: _activityLabels.entries
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e.key,
                                  child: Text(e.value),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _activityLevel = v);
                          },
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          key: ValueKey('goal_$_goalType'),
                          initialValue: _goalType,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Hedefiniz',
                            prefixIcon: Icon(Icons.flag_outlined),
                          ),
                          items: _goalLabels.entries
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e.key,
                                  child: Text(e.value),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _goalType = v);
                          },
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: _saving ? null : _saveProfile,
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: const Text('Hedefleri Hesapla ve Kaydet'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Hesap Güvenliği ve Bildirimler
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.notifications_active_outlined,
                        color: Colors.green,
                      ),
                      title: const Text('Bildirimler & Öğün Hatırlatıcıları'),
                      subtitle: const Text(
                        'Öğün saatleri, su hatırlatıcısı ve test bildirimi',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.pushNamed(context, AppRoutes.notifications);
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.lock_reset_outlined,
                        color: Colors.blueGrey,
                      ),
                      title: const Text('Şifremi Değiştir'),
                      subtitle: const Text(
                        'Mevcut şifreni doğrulayarak yeni şifre belirle',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => showChangePasswordDialog(
                        context,
                        authController: widget.authController,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Çıkış Yap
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
                  await widget.authController.logout();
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
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}

class _ProfileMetric extends StatelessWidget {
  final String label;
  final String value;
  final String sub;

  const _ProfileMetric({
    required this.label,
    required this.value,
    required this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        Text(
          sub,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}
