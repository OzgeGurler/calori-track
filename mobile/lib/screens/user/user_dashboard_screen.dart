import 'package:flutter/material.dart';

import '../../models/meal_log_model.dart';
import '../../navigation/app_routes.dart';
import '../../services/api_exception.dart';
import '../../state/auth_controller.dart';
import '../../widgets/macro_progress_bar.dart';
import 'food_search_screen.dart';

class UserDashboardScreen extends StatefulWidget {
  final AuthController authController;
  final VoidCallback onOpenProfile;

  const UserDashboardScreen({
    super.key,
    required this.authController,
    required this.onOpenProfile,
  });

  @override
  State<UserDashboardScreen> createState() => UserDashboardScreenState();
}

class UserDashboardScreenState extends State<UserDashboardScreen> {
  DateTime _selectedDate = DateTime.now();
  DashboardData? _dashboard;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data =
          await widget.authController.api.getDashboard(date: _selectedDate);
      if (!mounted) return;
      setState(() => _dashboard = data);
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

  Future<void> _changeDate(int deltaDays) async {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: deltaDays));
    });
    await loadDashboard();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      await loadDashboard();
    }
  }

  Future<void> _openAddFoodForMeal(String mealType) async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => FoodSearchScreen(
          authController: widget.authController,
          initialMealType: mealType,
          logDate: _selectedDate,
        ),
      ),
    );
    if (added == true) {
      await loadDashboard();
    }
  }

  Future<void> _deleteMealItem(DashboardMealItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Öğün Kaydını Sil'),
        content: Text('"${item.name}" kaydını silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await widget.authController.api.deleteMealLog(item.logId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${item.name} silindi.')),
      );
      await loadDashboard();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  bool get _isToday {
    final now = DateTime.now();
    return _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;
  }

  String get _formattedDateLabel {
    final d = _selectedDate.day.toString().padLeft(2, '0');
    final m = _selectedDate.month.toString().padLeft(2, '0');
    final y = _selectedDate.year;
    return _isToday ? 'Bugün ($d.$m.$y)' : '$d.$m.$y';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _dashboard == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _dashboard == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_outlined,
                  size: 52, color: Colors.grey.shade500),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: loadDashboard,
                icon: const Icon(Icons.refresh),
                label: const Text('Tekrar Dene'),
              ),
            ],
          ),
        ),
      );
    }

    final data = _dashboard!;
    final targetCalories =
        data.targets.calories <= 0 ? 2000.0 : data.targets.calories;
    final progress = (data.totals.calories / targetCalories).clamp(0.0, 1.0);
    final isOverTarget = data.totals.calories > targetCalories;

    return RefreshIndicator(
      onRefresh: loadDashboard,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Tarih Seçici & VKİ Özeti
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Önceki Gün',
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => _changeDate(-1),
                  ),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: _pickDate,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.calendar_today_outlined, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              _formattedDateLabel,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Sonraki Gün',
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => _changeDate(1),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Kalori ve Makro Özet Kartı
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Günlük Kalori Özeti',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.monitor_weight_outlined,
                            size: 16),
                        label: Text(
                          data.userBmi != null
                              ? 'VKİ: ${data.userBmi!.toStringAsFixed(1)}'
                              : 'VKİ Hesapla',
                        ),
                        backgroundColor: Colors.green.shade50,
                        onPressed: widget.onOpenProfile,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _CalorieStat(
                        label: 'Alınan',
                        value: data.totals.calories.round(),
                      ),
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 118,
                            height: 118,
                            child: CircularProgressIndicator(
                              value: progress,
                              strokeWidth: 10,
                              backgroundColor: Colors.grey.shade200,
                              color: isOverTarget
                                  ? Colors.deepOrange
                                  : Colors.green.shade700,
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${data.totals.remainingCalories.round()}',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                isOverTarget ? 'Hedef Aşıldı' : 'Kalan kcal',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isOverTarget
                                      ? Colors.deepOrange
                                      : Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      _CalorieStat(
                        label: 'Hedef',
                        value: targetCalories.round(),
                      ),
                    ],
                  ),
                  const Divider(height: 30),
                  Row(
                    children: [
                      Expanded(
                        child: MacroProgressBar(
                          name: 'Protein',
                          current: data.totals.protein,
                          target: data.targets.protein,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: MacroProgressBar(
                          name: 'Karbonhidrat',
                          current: data.totals.carbs,
                          target: data.targets.carbs,
                          color: Colors.orange,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: MacroProgressBar(
                          name: 'Yağ',
                          current: data.totals.fat,
                          target: data.targets.fat,
                          color: Colors.purple,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // 4 Öğün Kartı
          ...data.meals.entries.map(
            (entry) => _buildMealCard(entry.key, entry.value),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildMealCard(String mealName, List<DashboardMealItem> items) {
    final mealCalories = items.fold<double>(0, (sum, item) => sum + item.calories);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mealName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${mealCalories.round()} kcal • ${items.length} kayıt',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                IconButton.filledTonal(
                  tooltip: '$mealName öğününe besin ekle',
                  onPressed: () => _openAddFoodForMeal(mealName),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            if (items.isNotEmpty) const Divider(),
            ...items.map(
              (item) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: item.imageUrl.isNotEmpty
                      ? Image.network(
                          item.imageUrl,
                          width: 46,
                          height: 46,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _defaultFoodIcon(),
                        )
                      : _defaultFoodIcon(),
                ),
                title: Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  '${item.grams}g • P:${item.protein}g • K:${item.carbs}g • Y:${item.fat}g',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${item.calories.round()} kcal',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      tooltip: 'Kaydı sil',
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 20,
                        color: Colors.redAccent,
                      ),
                      onPressed: () => _deleteMealItem(item),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _defaultFoodIcon() {
    return Container(
      width: 46,
      height: 46,
      color: Colors.green.shade50,
      child: Icon(Icons.fastfood_outlined, color: Colors.green.shade700),
    );
  }
}

class _CalorieStat extends StatelessWidget {
  final String label;
  final int value;

  const _CalorieStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$value',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}
