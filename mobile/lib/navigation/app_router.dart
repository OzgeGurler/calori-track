import 'package:flutter/material.dart';

import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/user/food_search_screen.dart';
import '../screens/user/notification_settings_screen.dart';
import '../state/auth_controller.dart';
import 'admin_shell.dart';
import 'app_routes.dart';
import 'user_shell.dart';

class AppRouter {
  final AuthController authController;

  const AppRouter(this.authController);

  Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final routeName = settings.name ?? AppRoutes.splash;

    Widget buildScreen() {
      switch (routeName) {
        case AppRoutes.splash:
          return _AuthGate(authController: authController);

        case AppRoutes.login:
          if (authController.isAuthenticated) {
            return authController.isAdmin
                ? AdminShell(authController: authController)
                : UserShell(authController: authController);
          }
          return LoginScreen(authController: authController);

        case AppRoutes.register:
          if (authController.isAuthenticated) {
            return authController.isAdmin
                ? AdminShell(authController: authController)
                : UserShell(authController: authController);
          }
          return RegisterScreen(authController: authController);

        case AppRoutes.userHome:
          if (!authController.isAuthenticated) {
            return LoginScreen(authController: authController);
          }
          return UserShell(authController: authController);

        case AppRoutes.adminHome:
          if (!authController.isAuthenticated) {
            return LoginScreen(authController: authController);
          }
          // Rol bazlı rota koruması: admin olmayan kullanıcı /admin'e giremez
          if (!authController.isAdmin) {
            return UserShell(authController: authController);
          }
          return AdminShell(authController: authController);

        case AppRoutes.foodSearch:
          if (!authController.isAuthenticated) {
            return LoginScreen(authController: authController);
          }
          final mealType = settings.arguments as String?;
          return FoodSearchScreen(
            authController: authController,
            initialMealType: mealType,
          );

        case AppRoutes.notifications:
          if (!authController.isAuthenticated) {
            return LoginScreen(authController: authController);
          }
          return const NotificationSettingsScreen();

        default:
          return _AuthGate(authController: authController);
      }
    }

    return MaterialPageRoute(
      settings: settings,
      builder: (_) => buildScreen(),
    );
  }
}

class _AuthGate extends StatelessWidget {
  final AuthController authController;

  const _AuthGate({required this.authController});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: authController,
      builder: (context, _) {
        if (authController.isInitializing) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 14),
                  Text('CaloriTrack yükleniyor...'),
                ],
              ),
            ),
          );
        }

        if (!authController.isAuthenticated) {
          return LoginScreen(authController: authController);
        }

        if (authController.isAdmin) {
          return AdminShell(authController: authController);
        }

        return UserShell(authController: authController);
      },
    );
  }
}
