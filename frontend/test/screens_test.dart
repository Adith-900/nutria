import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:nutridiet/providers/auth_provider.dart';
import 'package:nutridiet/providers/ai_diet_provider.dart';
import 'package:nutridiet/providers/diet_provider.dart';
import 'package:nutridiet/screens/ai_diet_planner_screen.dart';
import 'package:nutridiet/screens/profile_screen.dart';
import 'package:nutridiet/screens/dashboard_screen.dart';

class FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  bool isAuthenticated = true;
  @override
  bool isLoading = false;
  @override
  String? errorMessage;
  @override
  bool get isAdmin => false;
  @override
  Map<String, dynamic>? userProfile = {
    'full_name': 'Test User',
    'phone_number': '1234567890',
    'height': 175.0,
    'weight': 70.0,
    'dietary_preference': 'VEGETARIAN',
    'activity_level': 'LIGHTLY_ACTIVE',
    'gender': 'MALE',
    'age': 25,
    'disease_conditions': ['Diabetes'],
  };

  @override
  Future<void> checkToken() async {}
  @override
  void clearErrors() {}
  @override
  Future<void> fetchProfile() async {}
  @override
  Future<bool> login(String email, String password) async => true;
  @override
  Future<void> logout() async {}
  @override
  Future<bool> register({required String email, required String password, required String fullName, String? phone, String? gender, DateTime? dob, double? height, double? weight, String? activityLevel, String? dietPref, List<String>? conditions}) async => true;
  @override
  Future<bool> updateProfile(Map<String, dynamic> updatedData) async => true;
}

void main() {
  testWidgets('ProfileScreen renders for authenticated user', (WidgetTester tester) async {
    final fakeAuth = FakeAuthProvider();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: fakeAuth),
        ],
        child: const MaterialApp(
          home: ProfileScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Test User'), findsOneWidget);
  });

  testWidgets('AIDietPlannerScreen renders for authenticated user', (WidgetTester tester) async {
    final fakeAuth = FakeAuthProvider();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: fakeAuth),
          ChangeNotifierProvider(create: (_) => AIDietProvider()),
        ],
        child: const MaterialApp(
          home: AIDietPlannerScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('AI Diet Planner'), findsWidgets);
  });

  testWidgets('HomeDashboard tab switching to AI Diet (3) and Profile (4)', (WidgetTester tester) async {
    final fakeAuth = FakeAuthProvider();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: fakeAuth),
          ChangeNotifierProvider(create: (_) => AIDietProvider()),
          ChangeNotifierProvider(create: (_) => DietProvider()),
        ],
        child: const MaterialApp(
          home: HomeDashboard(),
        ),
      ),
    );
    await tester.pump();

    // Tap AI Diet bottom nav item
    await tester.tap(find.text('AI Diet'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Tap Profile bottom nav item
    await tester.tap(find.text('Profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  });
}
