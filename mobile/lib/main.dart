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
        colorSchemeSeed: const Color(0xFF2E7D32), // Sağlıklı yaşam yeşili
        scaffoldBackgroundColor: const Color(0xFFF6F8F7),
      ),
      home: const DashboardScreen(),
    );
  }
}

// --- VERİ MODELLERİ (Backend API ile eşleşecek yapı) ---
class FoodItem {
  final String name;
  final String imageUrl;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final int grams;

  FoodItem({
    required this.name,
    required this.imageUrl,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.grams = 100,
  });
}

// --- ANA EKRAN (DASHBOARD) ---
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Örnek kullanıcı hedefleri (Backend'deki Mifflin-St Jeor hesabından gelecek)
  final double targetCalories = 2100;
  final double targetProtein = 130;
  final double targetCarbs = 240;
  final double targetFat = 65;
  final double userBmi = 22.4; // Normal Kilo

  // Öğün listeleri
  final Map<String, List<FoodItem>> meals = {
    'Kahvaltı': [
      FoodItem(
        name: 'Haşlanmış Yumurta (2 Adet)',
        imageUrl:
            'https://images.unsplash.com/photo-1482049016688-2d3e1b311543?w=200',
        calories: 155,
        protein: 12.6,
        carbs: 1.1,
        fat: 10.6,
        grams: 100,
      ),
    ],
    'Öğle Yemeği': [],
    'Akşam Yemeği': [],
  };

  // Günlük toplamları hesapla
  double get totalCalories => meals.values
      .expand((list) => list)
      .fold(0, (sum, item) => sum + item.calories);

  double get totalProtein => meals.values
      .expand((list) => list)
      .fold(0, (sum, item) => sum + item.protein);

  double get totalCarbs => meals.values
      .expand((list) => list)
      .fold(0, (sum, item) => sum + item.carbs);

  double get totalFat => meals.values
      .expand((list) => list)
      .fold(0, (sum, item) => sum + item.fat);

  void _openFoodSearch(String mealType) async {
    final FoodItem? selectedFood = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FoodSearchScreen(mealType: mealType),
      ),
    );

    if (selectedFood != null) {
      setState(() {
        meals[mealType]!.add(selectedFood);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    double remainingCalories = (targetCalories - totalCalories).clamp(
      0,
      targetCalories,
    );
    double progress = (totalCalories / targetCalories).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Günlük Özet',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          Chip(
            label: Text('VKİ: ${userBmi.toStringAsFixed(1)}'),
            backgroundColor: Colors.green.shade100,
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () {
              // Profil & Hedef belirleme ekranına geçiş
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. KALORİ VE MAKRO ÖZET KARTI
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
                        _buildCalorieStat('Hedef', targetCalories.toInt()),
                      ],
                    ),
                    const Divider(height: 32),
                    // Makro İlerleme Çubukları
                    Row(
                      children: [
                        Expanded(
                          child: _buildMacroBar(
                            'Protein',
                            totalProtein,
                            targetProtein,
                            Colors.blue,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildMacroBar(
                            'Karbonhidrat',
                            totalCarbs,
                            targetCarbs,
                            Colors.orange,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildMacroBar(
                            'Yağ',
                            totalFat,
                            targetFat,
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

            // 2. ÖĞÜN KARTLARI (Kahvaltı, Öğle, Akşam)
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
    double mealCalories = items.fold(0, (sum, item) => sum + item.calories);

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
                title: Text(food.name, style: const TextStyle(fontSize: 14)),
                subtitle: Text(
                  'P: ${food.protein}g • K: ${food.carbs}g • Y: ${food.fat}g',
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

// --- BESİN ARAMA VE GÖRSEL ÖNİZLEME EKRANI ---
class FoodSearchScreen extends StatelessWidget {
  final String mealType;
  const FoodSearchScreen({super.key, required this.mealType});

  @override
  Widget build(BuildContext context) {
    // İleride Backend'deki gerçek USDA / FatSecret API'den dolacak örnek liste
    final List<FoodItem> sampleFoods = [
      FoodItem(
        name: 'Izgara Tavuk Göğsü (100g)',
        imageUrl:
            'https://images.unsplash.com/photo-1532550907401-a500c9a57435?w=200',
        calories: 165,
        protein: 31.0,
        carbs: 0.0,
        fat: 3.6,
      ),
      FoodItem(
        name: 'Yulaf Ezmesi (100g)',
        imageUrl:
            'https://images.unsplash.com/photo-1517673132405-a56a62b18caf?w=200',
        calories: 389,
        protein: 16.9,
        carbs: 66.3,
        fat: 6.9,
      ),
      FoodItem(
        name: 'Zeytinyağlı Mercimek Çorbası (1 Kase)',
        imageUrl:
            'https://images.unsplash.com/photo-1547592166-23ac45744acd?w=200',
        calories: 180,
        protein: 9.0,
        carbs: 26.0,
        fat: 4.5,
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text('$mealType - Besin Ekle')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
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
              itemCount: sampleFoods.length,
              itemBuilder: (context, index) {
                final food = sampleFoods[index];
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
                      food.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${food.calories.toInt()} kcal | P:${food.protein}g K:${food.carbs}g Y:${food.fat}g',
                    ),
                    trailing: const Icon(Icons.add_circle, color: Colors.green),
                    onTap: () => Navigator.pop(context, food),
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
