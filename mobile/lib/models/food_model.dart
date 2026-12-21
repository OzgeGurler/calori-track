class FoodModel {
  final int id;
  final String name;
  final String? brand;
  final String? imageUrl;
  final int servingGrams;
  final String? servingLabel;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final String source;
  final bool isVerified;

  const FoodModel({
    required this.id,
    required this.name,
    required this.brand,
    required this.imageUrl,
    required this.servingGrams,
    required this.servingLabel,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.source,
    required this.isVerified,
  });

  factory FoodModel.fromJson(Map<String, dynamic> json) {
    return FoodModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] as String?) ?? '',
      brand: json['brand'] as String?,
      imageUrl: json['image_url'] as String?,
      servingGrams: (json['serving_grams'] as num?)?.toInt() ?? 100,
      servingLabel: json['serving_label'] as String?,
      calories: (json['calories'] as num?)?.toDouble() ?? 0,
      protein: (json['protein'] as num?)?.toDouble() ?? 0,
      carbs: (json['carbs'] as num?)?.toDouble() ?? 0,
      fat: (json['fat'] as num?)?.toDouble() ?? 0,
      source: (json['source'] as String?) ?? 'local',
      isVerified: (json['is_verified'] as bool?) ?? false,
    );
  }

  String get sourceLabel {
    switch (source) {
      case 'local':
        return 'Yerel';
      case 'openfoodfacts':
        return 'OpenFoodFacts';
      case 'usda':
        return 'USDA';
      case 'fatsecret':
        return 'FatSecret';
      case 'user_custom':
        return 'Kullanıcı';
      default:
        return source;
    }
  }
}

class FoodUpdatePayload {
  final String? name;
  final String? brand;
  final String? imageUrl;
  final int? servingGrams;
  final String? servingLabel;
  final double? calories;
  final double? protein;
  final double? carbs;
  final double? fat;
  final bool? isVerified;

  const FoodUpdatePayload({
    this.name,
    this.brand,
    this.imageUrl,
    this.servingGrams,
    this.servingLabel,
    this.calories,
    this.protein,
    this.carbs,
    this.fat,
    this.isVerified,
  });

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (name != null) map['name'] = name;
    if (brand != null) map['brand'] = brand;
    if (imageUrl != null) map['image_url'] = imageUrl;
    if (servingGrams != null) map['serving_grams'] = servingGrams;
    if (servingLabel != null) map['serving_label'] = servingLabel;
    if (calories != null) map['calories'] = calories;
    if (protein != null) map['protein'] = protein;
    if (carbs != null) map['carbs'] = carbs;
    if (fat != null) map['fat'] = fat;
    if (isVerified != null) map['is_verified'] = isVerified;
    return map;
  }
}

class FoodCreatePayload {
  final String name;
  final String? brand;
  final String? imageUrl;
  final int servingGrams;
  final String servingLabel;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final String source;

  const FoodCreatePayload({
    required this.name,
    this.brand,
    this.imageUrl,
    this.servingGrams = 100,
    this.servingLabel = '100g',
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.source = 'local',
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name.trim(),
      'brand': brand != null && brand!.trim().isNotEmpty ? brand!.trim() : null,
      'image_url': imageUrl != null && imageUrl!.trim().isNotEmpty
          ? imageUrl!.trim()
          : null,
      'serving_grams': servingGrams,
      'serving_label':
          servingLabel.trim().isNotEmpty ? servingLabel.trim() : '${servingGrams}g',
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'source': source,
    };
  }
}
