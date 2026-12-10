import 'package:flutter/material.dart';

void main() {
  runApp(const CaloriTrackApp());
}

class CaloriTrackApp extends StatelessWidget {
  const CaloriTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CaloriTrack',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2E7D32),
        scaffoldBackgroundColor: const Color(0xFFF6F8F7),
      ),
      home: const DashboardScreen(),
    );
  }
}

// --- VERİ MODELLERİ ---
class UserProfile {
  int age;
  String gender; // 'male' veya 'female'
  double heightCm;
  double weightKg;
  double activityMultiplier; // 1.2 - 1.9
  String goal; // 'lose', 'maintain', 'gain'

  UserProfile({
    this.age = 21,
    this.gender = 'female',
    this.heightCm = 165,
    this.weightKg = 58,
    this.activityMultiplier = 1.375,
    this.goal = 'maintain',
  });

  double get bmi {
    final heightM = heightCm / 100;
    return weightKg / (heightM * heightM);
  }

  String get bmiCategory {
    if (bmi < 18.5) return 'Zayıf';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Fazla Kilolu';
    return 'Obez';
  }

  double get bmr {
    final base = (10 * weightKg) + (6.25 * heightCm) - (5 * age);
    return gender == 'male' ? base + 5 : base - 161;
  }

  double get targetCalories {
    final tdee = bmr * activityMultiplier;
    if (goal == 'lose') return (tdee - 500).clamp(1200, 6000);
    if (goal == 'gain') return tdee + 400;
    return tdee;
  }

  double get targetProtein => (targetCalories * 0.25) / 4;
  double get targetCarbs => (targetCalories * 0.50) / 4;
  double get targetFat => (targetCalories * 0.25) / 9;
}

class FoodItem {
  final String name;
  final String imageUrl;
  final double caloriesPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatPer100g;
  final int grams;

  FoodItem({
    required this.name,
    required this.imageUrl,
    required this.caloriesPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatPer100g,
    this.grams = 100,
  });

  double get calories => (caloriesPer100g * grams) / 100;
  double get protein => (proteinPer100g * grams) / 100;
  double get carbs => (carbsPer100g * grams) / 100;
  double get fat => (fatPer100g * grams) / 100;

  FoodItem copyWithGrams(int newGrams) {
    return FoodItem(
      name: name,
      imageUrl: imageUrl,
      caloriesPer100g: caloriesPer100g,
      proteinPer100g: proteinPer100g,
      carbsPer100g: carbsPer100g,
      fatPer100g: fatPer100g,
      grams: newGrams,
    );
  }
}

// --- ANA EKRAN (DASHBOARD) ---
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  UserProfile profile = UserProfile();

  final Map<String, List<FoodItem>> meals = {
    'Kahvaltı': [
      FoodItem(
        name: 'Haşlanmış Yumurta',
        imageUrl:
            'https://images.unsplash.com/photo-1482049016688-2d3e1b311543?w=200',
        caloriesPer100g: 155,
        proteinPer100g: 12.6,
        carbsPer100g: 1.1,
        fatPer100g: 10.6,
        grams: 100,
      ),
    ],
    'Öğle Yemeği': [],
    'Akşam Yemeği': [],
  };

  double get totalCalories =>
      meals.values.expand((l) => l).fold(0, (s, i) => s + i.calories);
  double get totalProtein =>
      meals.values.expand((l) => l).fold(0, (s, i) => s + i.protein);
  double get totalCarbs =>
      meals.values.expand((l) => l).fold(0, (s, i) => s + i.carbs);
  double get totalFat =>
      meals.values.expand((l) => l).fold(0, (s, i) => s + i.fat);

  void _openFoodSearch(String mealType) async {
    final FoodItem? selectedFood = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => FoodSearchScreen(mealType: mealType)),
    );

    if (selectedFood != null) {
      setState(() {
        meals[mealType]!.add(selectedFood);
      });
    }
  }

  void _openProfileSetup() async {
    final UserProfile? updatedProfile = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileSetupScreen(currentProfile: profile),
      ),
    );

    if (updatedProfile != null) {
      setState(() {
        profile = updatedProfile;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final remainingCalories = (profile.targetCalories - totalCalories).clamp(
      0,
      profile.targetCalories,
    );
    final progress = (totalCalories / profile.targetCalories).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Günlük Özet',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          Chip(
            label: Text(
              'VKİ: ${profile.bmi.toStringAsFixed(1)} (${profile.bmiCategory})',
            ),
            backgroundColor: Colors.green.shade100,
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profil ve Hedefler',
            onPressed: _openProfileSetup,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildCalorieStat('Alınan', totalCalories.toInt()),
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 110,
                              height: 110,
                              child: CircularProgressIndicator(
                                value: progress,
                                strokeWidth: 10,
                                backgroundColor: Colors.grey.shade200,
                                color: Colors.green.shade700,
                              ),
                            ),
                            Column(
                              children: [
                                Text(
                                  '${remainingCalories.toInt()}',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const Text(
                                  'Kalan kcal',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        _buildCalorieStat(
                          'Hedef',
                          profile.targetCalories.toInt(),
                        ),
                      ],
                    ),
                    const Divider(height: 32),
                    Row(
                      children: [
                        Expanded(
                          child: _buildMacroBar(
                            'Protein',
                            totalProtein,
                            profile.targetProtein,
                            Colors.blue,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildMacroBar(
                            'Karbonhidrat',
                            totalCarbs,
                            profile.targetCarbs,
                            Colors.orange,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildMacroBar(
                            'Yağ',
                            totalFat,
                            profile.targetFat,
                            Colors.purple,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            ...meals.keys.map(
              (mealName) => _buildMealCard(mealName, meals[mealName]!),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalorieStat(String label, int value) {
    return Column(
      children: [
        Text(
          '$value',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
      ],
    );
  }

  Widget _buildMacroBar(
    String name,
    double current,
    double target,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: (current / target).clamp(0.0, 1.0),
          backgroundColor: color.withValues(alpha: 0.15),
          color: color,
          minHeight: 6,
          borderRadius: BorderRadius.circular(4),
        ),
        const SizedBox(height: 4),
        Text(
          '${current.toInt()} / ${target.toInt()}g',
          style: const TextStyle(fontSize: 11, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildMealCard(String mealName, List<FoodItem> items) {
    final mealCalories = items.fold(0.0, (sum, item) => sum + item.calories);

    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                      '${mealCalories.toInt()} kcal',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                IconButton.filledTonal(
                  onPressed: () => _openFoodSearch(mealName),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            if (items.isNotEmpty) const Divider(),
            ...items.map(
              (food) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    food.imageUrl,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.fastfood, size: 40),
                  ),
                ),
                title: Text(
                  '${food.name} (${food.grams}g)',
                  style: const TextStyle(fontSize: 14),
                ),
                subtitle: Text(
                  'P: ${food.protein.toStringAsFixed(1)}g • K: ${food.carbs.toStringAsFixed(1)}g • Y: ${food.fat.toStringAsFixed(1)}g',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: Text(
                  '${food.calories.toInt()} kcal',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- PROFİL VE KALORİ/VKİ HESAPLAMA EKRANI ---
class ProfileSetupScreen extends StatefulWidget {
  final UserProfile currentProfile;
  const ProfileSetupScreen({super.key, required this.currentProfile});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  late TextEditingController _ageCtrl;
  late TextEditingController _heightCtrl;
  late TextEditingController _weightCtrl;
  late String _gender;
  late double _activity;
  late String _goal;

  @override
  void initState() {
    super.initState();
    _ageCtrl = TextEditingController(
      text: widget.currentProfile.age.toString(),
    );
    _heightCtrl = TextEditingController(
      text: widget.currentProfile.heightCm.toStringAsFixed(0),
    );
    _weightCtrl = TextEditingController(
      text: widget.currentProfile.weightKg.toStringAsFixed(1),
    );
    _gender = widget.currentProfile.gender;
    _activity = widget.currentProfile.activityMultiplier;
    _goal = widget.currentProfile.goal;
  }

  UserProfile get _previewProfile => UserProfile(
    age: int.tryParse(_ageCtrl.text) ?? 21,
    gender: _gender,
    heightCm: double.tryParse(_heightCtrl.text) ?? 165,
    weightKg: double.tryParse(_weightCtrl.text) ?? 58,
    activityMultiplier: _activity,
    goal: _goal,
  );

  @override
  Widget build(BuildContext context) {
    final preview = _previewProfile;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil & Hedef Hesapla')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: Colors.green.shade700,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        const Text(
                          'VKİ (BMI)',
                          style: TextStyle(color: Colors.white70),
                        ),
                        Text(
                          '${preview.bmi.toStringAsFixed(1)} (${preview.bmiCategory})',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        const Text(
                          'Günlük Hedef',
                          style: TextStyle(color: Colors.white70),
                        ),
                        Text(
                          '${preview.targetCalories.toInt()} kcal',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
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
              onSelectionChanged: (val) => setState(() => _gender = val.first),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ageCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Yaş',
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _heightCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Boy (cm)',
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _weightCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Kilo (kg)',
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<double>(
              initialValue: _activity,
              decoration: const InputDecoration(
                labelText: 'Aktivite Düzeyi',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
              items: const [
                DropdownMenuItem(
                  value: 1.2,
                  child: Text('Hareketsiz (Masa başı)'),
                ),
                DropdownMenuItem(
                  value: 1.375,
                  child: Text('Hafif Aktif (Haftada 1-3 gün spor)'),
                ),
                DropdownMenuItem(
                  value: 1.55,
                  child: Text('Orta Aktif (Haftada 3-5 gün spor)'),
                ),
                DropdownMenuItem(
                  value: 1.725,
                  child: Text('Çok Aktif (Haftada 6-7 gün spor)'),
                ),
              ],
              onChanged: (val) => setState(() => _activity = val!),
            ),
            const SizedBox(height: 16),
            const Text(
              'Hedefiniz Nedir?',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'lose', label: Text('Kilo Ver')),
                ButtonSegment(value: 'maintain', label: Text('Koru')),
                ButtonSegment(value: 'gain', label: Text('Kilo Al')),
              ],
              selected: {_goal},
              onSelectionChanged: (val) => setState(() => _goal = val.first),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, _previewProfile),
              icon: const Icon(Icons.check),
              label: const Text('Hedefleri Kaydet ve Uygula'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- BESİN ARAMA VE GRAMAJ SEÇME EKRANI ---
class FoodSearchScreen extends StatefulWidget {
  final String mealType;
  const FoodSearchScreen({super.key, required this.mealType});

  @override
  State<FoodSearchScreen> createState() => _FoodSearchScreenState();
}

class _FoodSearchScreenState extends State<FoodSearchScreen> {
  String _query = '';

  final List<FoodItem> allFoods = [
    FoodItem(
      name: 'Izgara Tavuk Göğsü',
      imageUrl:
          'https://images.unsplash.com/photo-1532550907401-a500c9a57435?w=200',
      caloriesPer100g: 165,
      proteinPer100g: 31.0,
      carbsPer100g: 0.0,
      fatPer100g: 3.6,
    ),
    FoodItem(
      name: 'Yulaf Ezmesi',
      imageUrl:
          'https://images.unsplash.com/photo-1517673132405-a56a62b18caf?w=200',
      caloriesPer100g: 389,
      proteinPer100g: 16.9,
      carbsPer100g: 66.3,
      fatPer100g: 6.9,
    ),
    FoodItem(
      name: 'Mercimek Çorbası',
      imageUrl:
          'https://images.unsplash.com/photo-1547592166-23ac45744acd?w=200',
      caloriesPer100g: 72,
      proteinPer100g: 3.6,
      carbsPer100g: 10.4,
      fatPer100g: 1.8,
    ),
    FoodItem(
      name: 'Pirinç Pilavı',
      imageUrl:
          'https://images.unsplash.com/photo-1516684732162-798a0062be99?w=200',
      caloriesPer100g: 130,
      proteinPer100g: 2.7,
      carbsPer100g: 28.0,
      fatPer100g: 0.3,
    ),
  ];

  void _showGramPicker(FoodItem food) {
    int selectedGrams = 100;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final preview = food.copyWithGrams(selectedGrams);
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  food.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '$selectedGrams gram = ${preview.calories.toInt()} kcal',
                  style: const TextStyle(fontSize: 16, color: Colors.green),
                ),
                Text(
                  'Protein: ${preview.protein.toStringAsFixed(1)}g • Karb: ${preview.carbs.toStringAsFixed(1)}g • Yağ: ${preview.fat.toStringAsFixed(1)}g',
                ),
                Slider(
                  value: selectedGrams.toDouble(),
                  min: 25,
                  max: 500,
                  divisions: 19,
                  label: '$selectedGrams g',
                  onChanged: (val) =>
                      setModalState(() => selectedGrams = val.toInt()),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.pop(context, preview);
                    },
                    child: Text('${widget.mealType} Öğününe Ekle'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = allFoods
        .where((f) => f.name.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text('${widget.mealType} - Besin Ekle')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (val) => setState(() => _query = val),
              decoration: InputDecoration(
                hintText: 'Yemek veya besin ara (örn: Tavuk, Yulaf)...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final food = filtered[index];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  color: Colors.white,
                  elevation: 0,
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        food.imageUrl,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                      ),
                    ),
                    title: Text(
                      '${food.name} (100g)',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${food.caloriesPer100g.toInt()} kcal | P:${food.proteinPer100g}g K:${food.carbsPer100g}g Y:${food.fatPer100g}g',
                    ),
                    trailing: const Icon(Icons.add_circle, color: Colors.green),
                    onTap: () => _showGramPicker(food),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
