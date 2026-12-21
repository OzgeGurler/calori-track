import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kalori_takip/main.dart';
import 'package:kalori_takip/models/admin_stats_model.dart';
import 'package:kalori_takip/models/food_model.dart';
import 'package:kalori_takip/models/meal_log_model.dart';
import 'package:kalori_takip/models/user_model.dart';
import 'package:kalori_takip/state/auth_controller.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Oturum yokken giriş ekranı açılır', (tester) async {
    final auth = AuthController();
    await auth.initialize();

    await tester.pumpWidget(CaloriTrackApp(authController: auth));
    await tester.pumpAndSettle();

    expect(find.text('CaloriTrack'), findsOneWidget);
    expect(find.text('Giriş Yap'), findsOneWidget);
    expect(find.text('Hesabınız yok mu? Kayıt Ol'), findsOneWidget);
  });

  test('Backend JSON modelleri doğru parse edilir', () {
    final user = UserModel.fromJson({
      'id': 1,
      'full_name': 'Demo Kullanıcı',
      'email': 'demo@caloritrack.com',
      'role': 'admin',
      'bmi': 22.4,
      'target_calories': 2100.0,
      'target_protein': 130.0,
      'target_carbs': 240.0,
      'target_fat': 65.0,
    });
    expect(user.isAdmin, isTrue);
    expect(user.targetCalories, 2100.0);

    final food = FoodModel.fromJson({
      'id': 2,
      'name': 'Izgara Tavuk Göğsü (100g)',
      'brand': null,
      'image_url': null,
      'serving_grams': 100,
      'serving_label': '100g',
      'calories': 165,
      'protein': 31.0,
      'carbs': 0.0,
      'fat': 3.6,
      'source': 'local',
      'is_verified': true,
    });
    expect(food.isVerified, isTrue);
    expect(food.sourceLabel, 'Yerel');

    final dashboard = DashboardData.fromJson({
      'date': '2026-12-20',
      'user_bmi': 22.4,
      'targets': {'calories': 2100, 'protein': 130, 'carbs': 240, 'fat': 65},
      'totals': {
        'calories': 155,
        'protein': 12.6,
        'carbs': 1.1,
        'fat': 10.6,
        'remaining_calories': 1945,
      },
      'meals': {
        'Kahvaltı': [
          {
            'log_id': 10,
            'food_id': 1,
            'name': 'Haşlanmış Yumurta (2 Adet)',
            'image_url': '',
            'grams': 100,
            'calories': 155,
            'protein': 12.6,
            'carbs': 1.1,
            'fat': 10.6,
          }
        ],
        'Öğle Yemeği': [],
        'Akşam Yemeği': [],
        'Ara Öğün': [],
      },
    });
    expect(dashboard.meals['Kahvaltı']!.length, 1);
    expect(dashboard.totals.remainingCalories, 1945);

    final stats = AdminStats.fromJson({
      'total_users': 5,
      'total_foods': 12,
      'verified_foods': 8,
      'pending_foods': 4,
      'today_meal_logs': 9,
    });
    expect(stats.pendingFoods, 4);
  });
}
