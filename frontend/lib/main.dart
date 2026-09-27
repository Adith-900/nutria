import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/diet_provider.dart';
import 'providers/admin_provider.dart';
import 'providers/ai_diet_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/auth_screens.dart';
import 'screens/dashboard_screen.dart';
import 'screens/disease_screens.dart';
import 'screens/food_screens.dart';
import 'screens/ai_diet_planner_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/admin_dashboard.dart';
import 'screens/diet_plan_history_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NutriaApp());
}

class NutriaApp extends StatelessWidget {
  const NutriaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => DietProvider()),
        ChangeNotifierProvider(create: (_) => AdminProvider()),
        ChangeNotifierProvider(create: (_) => AIDietProvider()),
      ],
      child: MaterialApp(
        title: 'Nutria',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system, // respect device theme settings
        debugShowCheckedModeBanner: false,
        initialRoute: '/',
        routes: {
          '/': (context) => const SplashScreen(),
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/home': (context) => const HomeDashboard(),
          '/disease': (context) => const DiseaseSearchScreen(),
          '/food': (context) => const FoodExplorerScreen(),
          '/ai-diet-planner': (context) => const AIDietPlannerScreen(),
          '/profile': (context) => const ProfileScreen(),
          '/history': (context) => const DietPlanHistoryScreen(),
          '/admin': (context) => const AdminDashboard(),
        },
      ),
    );
  }
}
