import 'package:flutter/material.dart';

import 'core/app_theme.dart';
import 'navigation/app_router.dart';
import 'navigation/app_routes.dart';
import 'services/notification_service.dart';
import 'state/auth_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  NotificationService.instance.initialize();
  final authController = AuthController()..initialize();
  runApp(CaloriTrackApp(authController: authController));
}

class CaloriTrackApp extends StatelessWidget {
  final AuthController authController;

  const CaloriTrackApp({super.key, required this.authController});

  @override
  Widget build(BuildContext context) {
    final router = AppRouter(authController);

    return MaterialApp(
      title: 'CaloriTrack',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      initialRoute: AppRoutes.splash,
      onGenerateRoute: router.onGenerateRoute,
    );
  }
}
