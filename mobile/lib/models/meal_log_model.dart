class MealTypes {
  static const List<String> all = [
    'Kahvaltı',
    'Öğle Yemeği',
    'Akşam Yemeği',
    'Ara Öğün',
  ];
}

class DashboardTargets {
  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  const DashboardTargets({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  factory DashboardTargets.fromJson(Map<String, dynamic> json) {
    return DashboardTargets(
      calories: (json['calories'] as num?)?.toDouble() ?? 2000,
      protein: (json['protein'] as num?)?.toDouble() ?? 120,
      carbs: (json['carbs'] as num?)?.toDouble() ?? 220,
      fat: (json['fat'] as num?)?.toDouble() ?? 65,
    );
  }
}

class DashboardTotals {
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double remainingCalories;

  const DashboardTotals({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.remainingCalories,
  });

  factory DashboardTotals.fromJson(Map<String, dynamic> json) {
    return DashboardTotals(
      calories: (json['calories'] as num?)?.toDouble() ?? 0,
      protein: (json['protein'] as num?)?.toDouble() ?? 0,
      carbs: (json['carbs'] as num?)?.toDouble() ?? 0,
      fat: (json['fat'] as num?)?.toDouble() ?? 0,
      remainingCalories: (json['remaining_calories'] as num?)?.toDouble() ?? 0,
    );
  }
}

class DashboardMealItem {
  final int logId;
  final int? foodId;
  final String name;
  final String imageUrl;
  final int grams;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  const DashboardMealItem({
    required this.logId,
    required this.foodId,
    required this.name,
    required this.imageUrl,
    required this.grams,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  factory DashboardMealItem.fromJson(Map<String, dynamic> json) {
    return DashboardMealItem(
      logId: (json['log_id'] as num).toInt(),
      foodId: (json['food_id'] as num?)?.toInt(),
      name: (json['name'] as String?) ?? '',
      imageUrl: (json['image_url'] as String?) ?? '',
      grams: (json['grams'] as num?)?.toInt() ?? 100,
      calories: (json['calories'] as num?)?.toDouble() ?? 0,
      protein: (json['protein'] as num?)?.toDouble() ?? 0,
      carbs: (json['carbs'] as num?)?.toDouble() ?? 0,
      fat: (json['fat'] as num?)?.toDouble() ?? 0,
    );
  }
}

class DashboardData {
  final String date;
  final double? userBmi;
  final DashboardTargets targets;
  final DashboardTotals totals;
  final Map<String, List<DashboardMealItem>> meals;

  const DashboardData({
    required this.date,
    required this.userBmi,
    required this.targets,
    required this.totals,
    required this.meals,
  });

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    final rawMeals = (json['meals'] as Map<String, dynamic>?) ?? {};
    final parsedMeals = <String, List<DashboardMealItem>>{};

    for (final mealType in MealTypes.all) {
      final list = (rawMeals[mealType] as List<dynamic>?) ?? const [];
      parsedMeals[mealType] = list
          .map((e) => DashboardMealItem.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    for (final entry in rawMeals.entries) {
      if (!parsedMeals.containsKey(entry.key)) {
        final list = (entry.value as List<dynamic>?) ?? const [];
        parsedMeals[entry.key] = list
            .map((e) => DashboardMealItem.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    }

    return DashboardData(
      date: (json['date'] as String?) ?? '',
      userBmi: (json['user_bmi'] as num?)?.toDouble(),
      targets: DashboardTargets.fromJson(
        (json['targets'] as Map<String, dynamic>?) ?? const {},
      ),
      totals: DashboardTotals.fromJson(
        (json['totals'] as Map<String, dynamic>?) ?? const {},
      ),
      meals: parsedMeals,
    );
  }
}
