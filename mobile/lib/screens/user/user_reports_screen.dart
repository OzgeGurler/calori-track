import 'package:flutter/material.dart';

import '../../models/meal_log_model.dart';
import '../../navigation/app_routes.dart';
import '../../services/api_exception.dart';
import '../../state/auth_controller.dart';
import '../../widgets/macro_progress_bar.dart';
import '../../widgets/report_charts.dart';

enum _ReportRange { today, last7Days }

class _FoodSummary {
  final String name;
  final int count;
  final int totalGrams;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  const _FoodSummary({
    required this.name,
    required this.count,
    required this.totalGrams,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });
}

class _MealCategoryReport {
  final String mealType;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final int itemCount;
  final List<DashboardMealItem> items;

  const _MealCategoryReport({
    required this.mealType,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.itemCount,
    required this.items,
  });
}

class UserReportsScreen extends StatefulWidget {
  final AuthController authController;

  const UserReportsScreen({super.key, required this.authController});

  @override
  State<UserReportsScreen> createState() => UserReportsScreenState();
}

class UserReportsScreenState extends State<UserReportsScreen> {
  _ReportRange _range = _ReportRange.today;
  String? _selectedMealFilter; // null = Tümü, aksi halde 'Kahvaltı' vb.
  bool _loading = true;
  String? _error;

  List<DateTime> _dates = const [];
  List<DashboardData> _dashboards = const [];

  static const Map<String, IconData> _mealIcons = {
    'Kahvaltı': Icons.free_breakfast_outlined,
    'Öğle Yemeği': Icons.lunch_dining_outlined,
    'Akşam Yemeği': Icons.dinner_dining_outlined,
    'Ara Öğün': Icons.cookie_outlined,
  };

  static const Map<String, Color> _mealColors = {
    'Kahvaltı': Color(0xFFFB8C00),
    'Öğle Yemeği': Color(0xFF2E7D32),
    'Akşam Yemeği': Color(0xFF3949AB),
    'Ara Öğün': Color(0xFF8E24AA),
  };

  static const List<String> _weekdayShort = [
    'Pzt',
    'Sal',
    'Çar',
    'Per',
    'Cum',
    'Cmt',
    'Paz',
  ];

  @override
  void initState() {
    super.initState();
    loadReports();
  }

  Future<void> loadReports() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final targetDates = _range == _ReportRange.today
          ? [today]
          : List.generate(
              7,
              (i) => today.subtract(Duration(days: 6 - i)),
            );

      final results = await Future.wait(
        targetDates.map(
          (date) => widget.authController.api.getDashboard(date: date),
        ),
      );

      if (!mounted) return;
      setState(() {
        _dates = targetDates;
        _dashboards = results;
      });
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

  List<DashboardMealItem> _itemsFor(
    DashboardData dashboard,
    String? mealFilter,
  ) {
    if (mealFilter != null) {
      return dashboard.meals[mealFilter] ?? const [];
    }
    return dashboard.meals.values.expand((list) => list).toList();
  }

  List<_MealCategoryReport> _buildMealReports() {
    return MealTypes.all.map((mealType) {
      final allItems = _dashboards
          .expand((d) => d.meals[mealType] ?? const <DashboardMealItem>[])
          .toList();
      final calories =
          allItems.fold<double>(0, (sum, item) => sum + item.calories);
      final protein =
          allItems.fold<double>(0, (sum, item) => sum + item.protein);
      final carbs = allItems.fold<double>(0, (sum, item) => sum + item.carbs);
      final fat = allItems.fold<double>(0, (sum, item) => sum + item.fat);

      return _MealCategoryReport(
        mealType: mealType,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
        itemCount: allItems.length,
        items: allItems,
      );
    }).toList();
  }

  List<_FoodSummary> _buildFoodSummaries(List<DashboardMealItem> items) {
    final map = <String, List<DashboardMealItem>>{};
    for (final item in items) {
      map.putIfAbsent(item.name, () => []).add(item);
    }

    final summaries = map.entries.map((entry) {
      final list = entry.value;
      return _FoodSummary(
        name: entry.key,
        count: list.length,
        totalGrams: list.fold<int>(0, (sum, e) => sum + e.grams),
        calories: list.fold<double>(0, (sum, e) => sum + e.calories),
        protein: list.fold<double>(0, (sum, e) => sum + e.protein),
        carbs: list.fold<double>(0, (sum, e) => sum + e.carbs),
        fat: list.fold<double>(0, (sum, e) => sum + e.fat),
      );
    }).toList();

    summaries.sort((a, b) => b.calories.compareTo(a.calories));
    return summaries;
  }

  int _calculateNutritionScore({
    required double totalCalories,
    required double targetCalories,
    required double totalProtein,
    required double targetProtein,
    required int activeMealCategories,
  }) {
    if (totalCalories <= 0) return 0;

    final calorieRatio = targetCalories > 0 ? totalCalories / targetCalories : 0;
    double calorieScore;
    if (calorieRatio >= 0.85 && calorieRatio <= 1.1) {
      calorieScore = 50;
    } else {
      final diff = (1.0 - calorieRatio).abs();
      calorieScore = (50 * (1.0 - diff)).clamp(5.0, 50.0);
    }

    final proteinRatio =
        targetProtein > 0 ? (totalProtein / targetProtein).clamp(0.0, 1.0) : 0.0;
    final proteinScore = proteinRatio * 30;
    final mealVarietyScore = (activeMealCategories / 3.0).clamp(0.0, 1.0) * 20;

    return (calorieScore + proteinScore + mealVarietyScore).round().clamp(0, 100);
  }

  String _scoreAdvice(int score, double totalCalories, double targetCalories) {
    if (totalCalories <= 0) {
      return 'Raporların ve beslenme skorunun oluşması için öğün kaydı ekleyin.';
    }
    if (score >= 85) {
      return 'Harika denge! Kalori ve makro hedeflerinizle çok uyumlu ilerliyorsunuz.';
    }
    if (totalCalories > targetCalories * 1.1) {
      return 'Kalori hedefinin biraz üzerine çıkılmış; akşam öğününde daha hafif seçenekler tercih edebilirsiniz.';
    }
    if (score >= 60) {
      return 'İyi gidiyorsunuz! Protein alımınızı ve öğün çeşitliliğinizi artırarak skorunuzu yükseltebilirsiniz.';
    }
    return 'Günlük hedefin oldukça altındasınız; ana öğünleri düzenli kaydederek tam analiz alabilirsiniz.';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _dashboards.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _dashboards.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bar_chart_outlined,
                  size: 52, color: Colors.grey.shade500),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: loadReports,
                icon: const Icon(Icons.refresh),
                label: const Text('Tekrar Dene'),
              ),
            ],
          ),
        ),
      );
    }

    final latest = _dashboards.last;
    final dayCount = _dashboards.length;
    final mealReports = _buildMealReports();

    final filteredItems = _dashboards
        .expand((d) => _itemsFor(d, _selectedMealFilter))
        .toList();

    final totalCalories =
        filteredItems.fold<double>(0, (sum, e) => sum + e.calories);
    final totalProtein =
        filteredItems.fold<double>(0, (sum, e) => sum + e.protein);
    final totalCarbs = filteredItems.fold<double>(0, (sum, e) => sum + e.carbs);
    final totalFat = filteredItems.fold<double>(0, (sum, e) => sum + e.fat);

    final allPeriodCalories =
        mealReports.fold<double>(0, (sum, m) => sum + m.calories);

    final periodTargetCalories = latest.targets.calories * dayCount;
    final periodTargetProtein = latest.targets.protein * dayCount;
    final periodTargetCarbs = latest.targets.carbs * dayCount;
    final periodTargetFat = latest.targets.fat * dayCount;

    final activeMealCount =
        mealReports.where((m) => m.itemCount > 0).length;
    final score = _calculateNutritionScore(
      totalCalories: allPeriodCalories,
      targetCalories: periodTargetCalories,
      totalProtein: mealReports.fold<double>(0, (s, m) => s + m.protein),
      targetProtein: periodTargetProtein,
      activeMealCategories: activeMealCount,
    );

    final foodSummaries = _buildFoodSummaries(filteredItems);

    final barPoints = List.generate(_dashboards.length, (index) {
      final d = _dashboards[index];
      final date = _dates[index];
      final dayItems = _itemsFor(d, _selectedMealFilter);
      final dayCal = dayItems.fold<double>(0, (s, e) => s + e.calories);
      return DailyBarPoint(
        label: _weekdayShort[date.weekday - 1],
        calories: dayCal,
        isSelected: index == _dashboards.length - 1,
      );
    });

    final filterTitle = _selectedMealFilter ?? 'Tüm Öğünler';
    final shareOfTotal = allPeriodCalories > 0
        ? (totalCalories / allPeriodCalories) * 100
        : 0.0;

    return RefreshIndicator(
      onRefresh: loadReports,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. DÖNEM SEÇİCİ (BUGÜN / SON 7 GÜN)
          SegmentedButton<_ReportRange>(
            segments: const [
              ButtonSegment(
                value: _ReportRange.today,
                label: Text('Bugün'),
                icon: Icon(Icons.today_outlined),
              ),
              ButtonSegment(
                value: _ReportRange.last7Days,
                label: Text('Son 7 Gün'),
                icon: Icon(Icons.date_range_outlined),
              ),
            ],
            selected: {_range},
            onSelectionChanged: (selection) {
              setState(() => _range = selection.first);
              loadReports();
            },
          ),
          const SizedBox(height: 12),

          // 2. ÖĞÜN FİLTRESİ (TÜMÜ / KAHVALTI / ÖĞLE / AKŞAM / ARA ÖĞÜN)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Tüm Öğünler'),
                  selected: _selectedMealFilter == null,
                  onSelected: (_) =>
                      setState(() => _selectedMealFilter = null),
                ),
                const SizedBox(width: 8),
                ...MealTypes.all.map((meal) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: Icon(_mealIcons[meal], size: 16),
                      label: Text(meal),
                      selected: _selectedMealFilter == meal,
                      onSelected: (_) =>
                          setState(() => _selectedMealFilter = meal),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. ÖZGÜN BESLENME DENGE SKORU KARTI
          Card(
            color: Colors.green.shade800,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 68,
                        height: 68,
                        child: CircularProgressIndicator(
                          value: score / 100.0,
                          strokeWidth: 7,
                          backgroundColor: Colors.white24,
                          color: Colors.amberAccent,
                        ),
                      ),
                      Text(
                        '$score',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Beslenme Denge Skoru',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.auto_awesome,
                              size: 16,
                              color: Colors.amber.shade200,
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _scoreAdvice(
                            score,
                            allPeriodCalories,
                            periodTargetCalories,
                          ),
                          style: TextStyle(
                            color: Colors.green.shade50,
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
          const SizedBox(height: 14),

          // 4. KALORİ RAPORU KARTI
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Kalori Raporu • $filterTitle',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_selectedMealFilter != null)
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text('Pay: %${shareOfTotal.round()}'),
                          backgroundColor: Colors.green.shade50,
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _ReportMetric(
                        label: 'Toplam Kalori',
                        value: '${totalCalories.round()}',
                        unit: 'kcal',
                      ),
                      _ReportMetric(
                        label: _range == _ReportRange.last7Days
                            ? 'Günlük Ort.'
                            : 'Günlük Hedef',
                        value: _range == _ReportRange.last7Days
                            ? '${(totalCalories / dayCount).round()}'
                            : '${latest.targets.calories.round()}',
                        unit: 'kcal',
                      ),
                      _ReportMetric(
                        label: 'Besin Kaydı',
                        value: '${filteredItems.length}',
                        unit: 'adet',
                      ),
                    ],
                  ),
                  if (_range == _ReportRange.last7Days) ...[
                    const Divider(height: 26),
                    Text(
                      '7 Günlük Kalori Trendi ($filterTitle)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    WeeklyCaloriesBarChart(
                      points: barPoints,
                      targetCalories: _selectedMealFilter == null
                          ? latest.targets.calories
                          : 0,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 5. MAKRO RAPORU (DONUT GRAFİK + HEDEF ÇUBUKLARI)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Makro Dağılımı • $filterTitle',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  MacroDonutChart(
                    protein: totalProtein,
                    carbs: totalCarbs,
                    fat: totalFat,
                    totalCalories: totalCalories,
                    centerSubtitle:
                        _selectedMealFilter ?? 'Toplam kcal',
                  ),
                  if (_selectedMealFilter == null) ...[
                    const Divider(height: 26),
                    Row(
                      children: [
                        Expanded(
                          child: MacroProgressBar(
                            name: 'Protein',
                            current: totalProtein,
                            target: periodTargetProtein,
                            color: Colors.blue,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: MacroProgressBar(
                            name: 'Karbonhidrat',
                            current: totalCarbs,
                            target: periodTargetCarbs,
                            color: Colors.orange,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: MacroProgressBar(
                            name: 'Yağ',
                            current: totalFat,
                            target: periodTargetFat,
                            color: Colors.purple,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 6. ÖĞÜN BAZLI DETAYLI RAPOR (KAHVALTI / ÖĞLE / AKŞAM / ARA ÖĞÜN AYRI AYRI)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Öğün Bazlı Rapor',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Detaylı makro ve besin raporu için herhangi bir öğüne dokunun.',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 14),
                  ...mealReports.map((report) {
                    final ratio = allPeriodCalories > 0
                        ? (report.calories / allPeriodCalories).clamp(0.0, 1.0)
                        : 0.0;
                    final color = _mealColors[report.mealType] ?? Colors.green;
                    final isSelected = _selectedMealFilter == report.mealType;

                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        setState(() {
                          _selectedMealFilter =
                              isSelected ? null : report.mealType;
                        });
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? color.withValues(alpha: 0.09)
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? color
                                : Colors.grey.shade200,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  _mealIcons[report.mealType],
                                  color: color,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    report.mealType,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${report.calories.round()} kcal (%${(ratio * 100).round()})',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: color,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: ratio,
                              minHeight: 6,
                              borderRadius: BorderRadius.circular(4),
                              backgroundColor: color.withValues(alpha: 0.14),
                              color: color,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'P: ${report.protein.toStringAsFixed(1)}g  •  '
                                  'K: ${report.carbs.toStringAsFixed(1)}g  •  '
                                  'Y: ${report.fat.toStringAsFixed(1)}g',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                                Text(
                                  '${report.itemCount} besin',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 7. BESİN RAPORU (EN ÇOK KALORİ SAĞLAYAN / TÜKETİLEN BESİNLER)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Besin Raporu • $filterTitle',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Seçili kategoride tüketilen besinlerin toplam kalori ve makro kırılımı',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 12),
                  if (foodSummaries.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          '$filterTitle için kayıtlı besin bulunmuyor.',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ),
                    )
                  else
                    ...foodSummaries.asMap().entries.map((entry) {
                      final rank = entry.key + 1;
                      final food = entry.value;
                      return Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 17,
                              backgroundColor: rank == 1
                                  ? Colors.amber.shade100
                                  : Colors.green.shade50,
                              child: Text(
                                '#$rank',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: rank == 1
                                      ? Colors.amber.shade900
                                      : Colors.green.shade800,
                                ),
                              ),
                            ),
                            title: Text(
                              food.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${food.count} kez • ${food.totalGrams}g • '
                              'P:${food.protein.toStringAsFixed(1)}g '
                              'K:${food.carbs.toStringAsFixed(1)}g '
                              'Y:${food.fat.toStringAsFixed(1)}g',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: Text(
                              '${food.calories.round()} kcal',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          if (rank < foodSummaries.length)
                            const Divider(height: 1),
                        ],
                      );
                    }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _ReportMetric extends StatelessWidget {
  final String label;
  final String value;
  final String unit;

  const _ReportMetric({
    required this.label,
    required this.value,
    required this.unit,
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
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        Text(
          unit,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}
