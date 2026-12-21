class AdminStats {
  final int totalUsers;
  final int totalFoods;
  final int verifiedFoods;
  final int pendingFoods;
  final int todayMealLogs;

  const AdminStats({
    required this.totalUsers,
    required this.totalFoods,
    required this.verifiedFoods,
    required this.pendingFoods,
    required this.todayMealLogs,
  });

  factory AdminStats.fromJson(Map<String, dynamic> json) {
    return AdminStats(
      totalUsers: (json['total_users'] as num?)?.toInt() ?? 0,
      totalFoods: (json['total_foods'] as num?)?.toInt() ?? 0,
      verifiedFoods: (json['verified_foods'] as num?)?.toInt() ?? 0,
      pendingFoods: (json['pending_foods'] as num?)?.toInt() ?? 0,
      todayMealLogs: (json['today_meal_logs'] as num?)?.toInt() ?? 0,
    );
  }
}
