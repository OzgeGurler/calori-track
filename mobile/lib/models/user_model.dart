class UserModel {
  final int id;
  final String fullName;
  final String email;
  final String role;
  final String? gender;
  final int? age;
  final double? heightCm;
  final double? weightKg;
  final String? activityLevel;
  final String? goalType;
  final double? bmi;
  final double targetCalories;
  final double targetProtein;
  final double targetCarbs;
  final double targetFat;
  final String? passwordHash;

  const UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.gender,
    this.age,
    this.heightCm,
    this.weightKg,
    this.activityLevel,
    this.goalType,
    required this.bmi,
    required this.targetCalories,
    required this.targetProtein,
    required this.targetCarbs,
    required this.targetFat,
    this.passwordHash,
  });

  bool get isAdmin => role == 'admin';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] as num).toInt(),
      fullName: (json['full_name'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      role: (json['role'] as String?) ?? 'user',
      gender: json['gender'] as String?,
      age: (json['age'] as num?)?.toInt(),
      heightCm: (json['height_cm'] as num?)?.toDouble(),
      weightKg: (json['weight_kg'] as num?)?.toDouble(),
      activityLevel: json['activity_level'] as String?,
      goalType: json['goal_type'] as String?,
      bmi: (json['bmi'] as num?)?.toDouble(),
      targetCalories: (json['target_calories'] as num?)?.toDouble() ?? 2000,
      targetProtein: (json['target_protein'] as num?)?.toDouble() ?? 120,
      targetCarbs: (json['target_carbs'] as num?)?.toDouble() ?? 220,
      targetFat: (json['target_fat'] as num?)?.toDouble() ?? 65,
      passwordHash: json['password_hash'] as String?,
    );
  }

  UserModel copyWith({
    String? fullName,
    String? email,
    String? role,
    String? gender,
    int? age,
    double? heightCm,
    double? weightKg,
    String? activityLevel,
    String? goalType,
    double? bmi,
    double? targetCalories,
    double? targetProtein,
    double? targetCarbs,
    double? targetFat,
  }) {
    return UserModel(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role ?? this.role,
      gender: gender ?? this.gender,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      activityLevel: activityLevel ?? this.activityLevel,
      goalType: goalType ?? this.goalType,
      bmi: bmi ?? this.bmi,
      targetCalories: targetCalories ?? this.targetCalories,
      targetProtein: targetProtein ?? this.targetProtein,
      targetCarbs: targetCarbs ?? this.targetCarbs,
      targetFat: targetFat ?? this.targetFat,
    );
  }
}

class AuthSession {
  final String accessToken;
  final String tokenType;
  final UserModel user;

  const AuthSession({
    required this.accessToken,
    required this.tokenType,
    required this.user,
  });

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      accessToken: json['access_token'] as String,
      tokenType: (json['token_type'] as String?) ?? 'bearer',
      user: UserModel.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}

class ProfileUpdatePayload {
  final String gender;
  final int age;
  final double heightCm;
  final double weightKg;
  final String activityLevel;
  final String goalType;

  const ProfileUpdatePayload({
    required this.gender,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.activityLevel,
    required this.goalType,
  });

  Map<String, dynamic> toJson() {
    return {
      'gender': gender,
      'age': age,
      'height_cm': heightCm,
      'weight_kg': weightKg,
      'activity_level': activityLevel,
      'goal_type': goalType,
    };
  }
}

class ProfileUpdateResult {
  final int userId;
  final String fullName;
  final double bmi;
  final double bmr;
  final double tdee;
  final double targetCalories;
  final double targetProtein;
  final double targetCarbs;
  final double targetFat;

  const ProfileUpdateResult({
    required this.userId,
    required this.fullName,
    required this.bmi,
    required this.bmr,
    required this.tdee,
    required this.targetCalories,
    required this.targetProtein,
    required this.targetCarbs,
    required this.targetFat,
  });

  factory ProfileUpdateResult.fromJson(Map<String, dynamic> json) {
    return ProfileUpdateResult(
      userId: (json['user_id'] as num).toInt(),
      fullName: (json['full_name'] as String?) ?? '',
      bmi: (json['bmi'] as num).toDouble(),
      bmr: (json['bmr'] as num).toDouble(),
      tdee: (json['tdee'] as num).toDouble(),
      targetCalories: (json['target_calories'] as num).toDouble(),
      targetProtein: (json['target_protein'] as num).toDouble(),
      targetCarbs: (json['target_carbs'] as num).toDouble(),
      targetFat: (json['target_fat'] as num).toDouble(),
    );
  }
}
