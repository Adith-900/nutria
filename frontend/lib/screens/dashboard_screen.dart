import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/diet_provider.dart';
import '../widgets/nutrition_card.dart';
import '../widgets/metric_chart.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/auth_modal.dart';
import '../services/api_service.dart';

// Tab screens
import 'disease_screens.dart';
import 'food_screens.dart';
import 'ai_diet_planner_screen.dart';
import 'profile_screen.dart';

class HomeDashboard extends StatefulWidget {
  const HomeDashboard({super.key});

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> {
  int _currentIndex = 0;
  String? _diseaseSearchQuery;
  String? _foodSearchQuery;
  String? _foodCategoryQuery;

  Widget _getScreen(int index, bool isAuthenticated) {
    switch (index) {
      case 0:
        return HomeScreenBody(
          onNavigateToTab: (targetIndex, {search, category}) {
            setState(() {
              _currentIndex = targetIndex;
              if (targetIndex == 1) {
                _diseaseSearchQuery = search;
              } else if (targetIndex == 2) {
                _foodSearchQuery = search;
                _foodCategoryQuery = category;
              }
            });
          },
        );
      case 1:
        final query = _diseaseSearchQuery;
        _diseaseSearchQuery = null;
        return DiseaseSearchScreen(initialSearch: query);
      case 2:
        final query = _foodSearchQuery;
        final cat = _foodCategoryQuery;
        _foodSearchQuery = null;
        _foodCategoryQuery = null;
        return FoodExplorerScreen(initialSearch: query, initialCategory: cat);
      case 3:
        return const AIDietPlannerScreen();
      case 4:
        if (!isAuthenticated) {
          return ProfileScreen(
            onGuestContinue: () {
              setState(() {
                _currentIndex = 0;
              });
            },
          );
        }
        return const ProfileScreen();
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isAuthenticated = authProvider.isAuthenticated;
    final currentBody = _getScreen(_currentIndex, isAuthenticated);

    // Dynamic Navigation Items — unified for all users
    const List<BottomNavigationBarItem> navItems = [
      BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: "Home"),
      BottomNavigationBarItem(icon: Icon(Icons.search), label: "Diseases"),
      BottomNavigationBarItem(icon: Icon(Icons.restaurant_menu), label: "Foods"),
      BottomNavigationBarItem(icon: Icon(Icons.auto_awesome), label: "AI Diet"),
      BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
    ];

    const List<NavigationRailDestination> railDestinations = [
      NavigationRailDestination(icon: Icon(Icons.dashboard), label: Text("Dashboard")),
      NavigationRailDestination(icon: Icon(Icons.search), label: Text("Disease Database")),
      NavigationRailDestination(icon: Icon(Icons.restaurant_menu), label: Text("Food Explorer")),
      NavigationRailDestination(icon: Icon(Icons.auto_awesome), label: Text("AI Diet Planner")),
      NavigationRailDestination(icon: Icon(Icons.person), label: Text("My Profile")),
    ];

    return Scaffold(
      body: ResponsiveLayout(
        mobileBody: Scaffold(
          body: currentBody,
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _currentIndex,
            selectedItemColor: const Color(0xFF0D9488),
            unselectedItemColor: Colors.grey,
            type: BottomNavigationBarType.fixed,
            items: navItems,
            onTap: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
          ),
        ),
        desktopBody: Row(
          children: [
            NavigationRail(
              extended: true,
              selectedIndex: _currentIndex,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'android/app/assets/logo.png',
                    height: 40,
                    width: 40,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              destinations: railDestinations,
              onDestinationSelected: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
            ),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(child: currentBody),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// HOME SCREEN BODY WIDGET
// ==========================================
class HomeScreenBody extends StatefulWidget {
  final Function(int, {String? search, String? category})? onNavigateToTab;
  const HomeScreenBody({super.key, this.onNavigateToTab});

  @override
  State<HomeScreenBody> createState() => _HomeScreenBodyState();
}

class _HomeScreenBodyState extends State<HomeScreenBody> {
  final _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<dynamic> _localDiseases = [];
  List<dynamic> _localFoods = [];
  bool _isSearching = false;
  String _searchQuery = "";

  List<dynamic> _allDiseases = [];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.isAuthenticated) {
        final diet = Provider.of<DietProvider>(context, listen: false);
        diet.fetchMetricLogs();
        diet.generateActiveRecommendations();
      }
      _loadAllDiseases();
    });
  }

  void _loadAllDiseases() async {
    try {
      final res = await ApiService.get('/diseases');
      if (mounted) {
        setState(() {
          _allDiseases = jsonDecode(res.body);
        });
      }
    } catch (e) {
      // ignore
    }
  }

  void _onSearchChanged(String val) async {
    final query = val.trim();
    setState(() {
      _searchQuery = query;
    });
    if (query.isEmpty) {
      setState(() {
        _localDiseases = [];
        _localFoods = [];
        _isSearching = false;
      });
      return;
    }
    setState(() {
      _isSearching = true;
    });
    try {
      final disRes = await ApiService.get('/diseases?search=${Uri.encodeComponent(query)}');
      final foodRes = await ApiService.get('/foods?search=${Uri.encodeComponent(query)}');
      if (mounted && _searchQuery == query) {
        setState(() {
          _localDiseases = jsonDecode(disRes.body);
          _localFoods = jsonDecode(foodRes.body);
        });
      }
    } catch (e) {
      // ignore
    } finally {
      if (mounted && _searchQuery == query) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  void _onPopularDiseaseTap(String diseaseName) {
    final matched = _allDiseases.firstWhere(
      (d) => d['name'].toString().toLowerCase().contains(diseaseName.toLowerCase()),
      orElse: () => null,
    );
    if (matched != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => DiseaseDetailScreen(diseaseId: matched['id']),
        ),
      );
    } else {
      if (widget.onNavigateToTab != null) {
        widget.onNavigateToTab!(1, search: diseaseName);
      }
    }
  }

  void _showLogCalorieDialog() {
    final calorieController = TextEditingController();
    final proteinController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Log Meal Intake"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: calorieController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Calories (kcal)"),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: proteinController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Protein (g)"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              final dialogContext = context;
              final cals = double.tryParse(calorieController.text) ?? 0.0;
              final prot = double.tryParse(proteinController.text) ?? 0.0;
              if (cals > 0 || prot > 0) {
                final dietProv = Provider.of<DietProvider>(dialogContext, listen: false);
                await dietProv.logTelemetry(
                  calories: cals,
                  protein: prot,
                );
              }
              if (mounted && dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text("Log"),
          )
        ],
      ),
    );
  }

  void _showLogWeightDialog() {
    final weightController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Log Current Weight"),
        content: TextField(
          controller: weightController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: "Weight (kg)"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              final dialogContext = context;
              final wt = double.tryParse(weightController.text) ?? 0.0;
              if (wt > 0) {
                final dietProv = Provider.of<DietProvider>(dialogContext, listen: false);
                final authProv = Provider.of<AuthProvider>(dialogContext, listen: false);
                await dietProv.logTelemetry(weight: wt);
                await authProv.fetchProfile();
              }
              if (mounted && dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text("Update"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final theme = Theme.of(context);
    final isAuthenticated = authProvider.isAuthenticated;
    final user = authProvider.userProfile;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Nutria"),
        actions: [
          if (isAuthenticated)
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: "Logout",
              onPressed: () async {
                await authProvider.logout();
              },
            )
          else
            TextButton.icon(
              icon: const Icon(Icons.login, size: 18),
              label: const Text("Sign In", style: TextStyle(fontWeight: FontWeight.bold)),
              onPressed: () {
                Navigator.pushNamed(context, '/login');
              },
            ),
        ],
      ),
      body: _buildBody(context, authProvider, theme, isAuthenticated, user),
    );
  }

  Widget _buildBody(BuildContext context, AuthProvider authProvider, ThemeData theme, bool isAuthenticated, Map<String, dynamic>? user) {
    if (_searchQuery.isNotEmpty) {
      return _buildSearchResultsView(theme);
    }

    final dietProvider = Provider.of<DietProvider>(context);

    return RefreshIndicator(
      onRefresh: () async {
        if (isAuthenticated) {
          await dietProvider.fetchMetricLogs();
          await dietProvider.generateActiveRecommendations();
        }
        _loadAllDiseases();
      },
      child: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildWelcomeCard(theme, isAuthenticated, user),
            const SizedBox(height: 16),
            _buildProminentSearchBar(theme),
            const SizedBox(height: 20),
            if (!isAuthenticated) ...[
              _buildConversionBanners(theme),
              const SizedBox(height: 20),
            ],
            _buildPopularDiseases(theme),
            const SizedBox(height: 20),
            _buildRecommendedCategories(theme),
            const SizedBox(height: 20),
            _buildQuickActions(theme, isAuthenticated),
            const SizedBox(height: 20),
            _buildNutritionTips(theme),
            if (isAuthenticated && user != null) ...[
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 20),
              Text("Quick Action Telemetry", style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 12.0),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.blue.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.local_drink, color: Colors.blue, size: 20),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    "Add Water",
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "${dietProvider.todayWaterIntake.toStringAsFixed(1)}L logged",
                                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              constraints: const BoxConstraints(),
                              padding: const EdgeInsets.all(4),
                              icon: const Icon(Icons.add_circle, size: 26, color: Colors.blue),
                              onPressed: () {
                                dietProvider.logTelemetry(water: 0.25);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 12.0),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.orange.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.restaurant, color: Colors.orange, size: 20),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    "Log Meal",
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "${dietProvider.todayCalorieIntake.toInt()} kcal",
                                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              constraints: const BoxConstraints(),
                              padding: const EdgeInsets.all(4),
                              icon: const Icon(Icons.add_circle, size: 26, color: Colors.orange),
                              onPressed: _showLogCalorieDialog,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text("Your Nutritional Goals", style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              if (dietProvider.activeRecommendations == null)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: NutritionCard(
                        title: "Calories",
                        current: dietProvider.todayCalorieIntake,
                        target: double.tryParse(dietProvider.activeRecommendations!['daily_calories'].toString()) ?? 2000.0,
                        unit: "kcal",
                        progressColor: Colors.orange,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: NutritionCard(
                        title: "Protein",
                        current: dietProvider.todayProteinIntake,
                        target: double.tryParse(dietProvider.activeRecommendations!['daily_protein'].toString()) ?? 70.0,
                        unit: "g",
                        progressColor: const Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                NutritionCard(
                  title: "Hydration",
                  current: dietProvider.todayWaterIntake,
                  target: double.tryParse(dietProvider.activeRecommendations!['daily_water'].toString()) ?? 2.5,
                  unit: "L",
                  progressColor: Colors.blue,
                ),
              ],
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Telemetry Analytics History", style: theme.textTheme.titleMedium),
                  TextButton.icon(
                    onPressed: _showLogWeightDialog,
                    icon: const Icon(Icons.scale),
                    label: const Text("Log Weight"),
                  )
                ],
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.water_drop, size: 16, color: Colors.blue),
                          const SizedBox(width: 6),
                          Text("Water Intake History",
                              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 180,
                        child: MetricChart(
                          data: dietProvider.metricLogs,
                          metricKey: "water_intake",
                          lineColor: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.monitor_weight, size: 16, color: theme.primaryColor),
                          const SizedBox(width: 6),
                          Text("Weight Trend",
                              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 180,
                        child: MetricChart(
                          data: dietProvider.metricLogs,
                          metricKey: "weight",
                          lineColor: theme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeCard(ThemeData theme, bool isAuthenticated, Map<String, dynamic>? user) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D9488), Color(0xFF0284C7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isAuthenticated && user != null) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Hello, ${user['full_name']}!",
                            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "BMI: ${user['bmi'] ?? 'N/A'} • Welcome back to your dashboard",
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (user['is_admin'] == true) ...[
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: theme.primaryColor,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          minimumSize: Size.zero,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () {
                          Navigator.pushNamed(context, '/admin');
                        },
                        icon: const Icon(Icons.admin_panel_settings, size: 18),
                        label: const Text("Admin", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ],
                  ],
                ),
              ] else ...[
                const Text(
                  "Welcome to Nutria",
                  style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text(
                  "Smart Nutrition Guidance for Better Health",
                  style: TextStyle(color: Colors.white70, fontSize: 15, fontStyle: FontStyle.italic),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: theme.primaryColor,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        minimumSize: Size.zero,
                      ),
                      onPressed: () {
                        Navigator.pushNamed(context, '/login');
                      },
                      child: const Text("Sign In"),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.white, width: 1.5),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        minimumSize: Size.zero,
                      ),
                      onPressed: () {
                        _scrollController.animateTo(
                          220,
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeInOut,
                        );
                      },
                      child: const Text("Explore Guest"),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProminentSearchBar(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark ? Colors.grey[850] : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: "Search diseases, foods, or nutrition advice...",
          prefixIcon: const Icon(Icons.search, color: Color(0xFF0D9488)),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _onSearchChanged("");
                  },
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.transparent,
        ),
        onChanged: _onSearchChanged,
      ),
    );
  }

  Widget _buildPopularDiseases(ThemeData theme) {
    final popular = ["Diabetes", "Hypertension", "Kidney Disease", "Fatty Liver", "PCOS", "Thyroid"];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Popular Disease Guidance", style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        SizedBox(
          height: 48,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: popular.length,
            itemBuilder: (context, index) {
              final disease = popular[index];
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ActionChip(
                  avatar: const Icon(Icons.local_hospital, size: 16, color: Color(0xFF0284C7)),
                  backgroundColor: theme.brightness == Brightness.dark ? Colors.grey[800] : const Color(0xFFE0F2FE),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  side: BorderSide.none,
                  label: Text(
                    disease,
                    style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0369A1)),
                  ),
                  onPressed: () => _onPopularDiseaseTap(disease),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRecommendedCategories(ThemeData theme) {
    final categories = ["FRUITS", "VEGETABLES", "GRAINS", "DAIRY", "MEAT", "SEAFOOD", "NUTS", "SEEDS", "BEVERAGES"];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Explore Food Categories", style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        SizedBox(
          height: 48,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final cat = categories[index];
              final displayName = cat[0] + cat.substring(1).toLowerCase();
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ActionChip(
                  backgroundColor: theme.brightness == Brightness.dark ? Colors.grey[800] : const Color(0xFFF1F5F9),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  side: BorderSide.none,
                  label: Text(
                    displayName,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  onPressed: () {
                    if (widget.onNavigateToTab != null) {
                      widget.onNavigateToTab!(2, category: cat);
                    }
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions(ThemeData theme, bool isAuthenticated) {
    final actions = [
      {"icon": Icons.search, "label": "Search Diseases", "tab": 1},
      {"icon": Icons.restaurant_menu, "label": "Explore Foods", "tab": 2},
      {"icon": Icons.auto_awesome, "label": "AI Diet Planner", "tab": 3},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Quick Navigation Actions", style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),

        // Prominent AI Diet Planner Card
        Card(
          clipBehavior: Clip.antiAlias,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.primaryColor.withValues(alpha: 0.06),
                  const Color(0xFF0284C7).withValues(alpha: 0.06),
                ],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.auto_awesome, color: theme.primaryColor, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "AI Diet Planner",
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.primaryColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Generate personalized meal plans using your health profile, dietary preferences, and medical conditions.",
                          style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      minimumSize: Size.zero,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () {
                      if (widget.onNavigateToTab != null) {
                        widget.onNavigateToTab!(3);
                      }
                    },
                    child: const Text("Generate Plan", style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Grid quick actions
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 0.95,
          children: actions.map((act) {
            return Card(
              elevation: 1,
              child: InkWell(
                onTap: () {
                  if (widget.onNavigateToTab != null) {
                    widget.onNavigateToTab!(act['tab'] as int);
                  }
                },
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 8.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(act['icon'] as IconData, color: theme.primaryColor, size: 24),
                      const SizedBox(height: 6),
                      Text(
                        act['label'] as String,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildNutritionTips(ThemeData theme) {
    final tips = [
      {"icon": Icons.local_drink, "color": Colors.blue, "title": "Hydration Tip", "content": "Drink at least 2.5L of water daily to support your metabolic rate and digestion."},
      {"icon": Icons.fiber_manual_record, "color": Colors.green, "title": "Dietary Fiber", "content": "Oats, beans, and broccoli are rich in soluble fiber which regulates blood glucose."},
      {"icon": Icons.restaurant, "color": Colors.orange, "title": "Heart Health", "content": "Cold-water fish like Salmon contain Omega-3 fatty acids that lower arterial inflammation."},
      {"icon": Icons.warning_amber, "color": Colors.red, "title": "Low Sodium Limits", "content": "When managing hypertension, restrict daily sodium intake to under 1500mg (about 2/3 tsp)."},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Daily Nutrition Education", style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: tips.length,
            itemBuilder: (context, index) {
              final tip = tips[index];
              return Container(
                width: 280,
                margin: const EdgeInsets.only(right: 12),
                child: Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.grey.withValues(alpha: 0.15)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(tip['icon'] as IconData, color: tip['color'] as Color, size: 24),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(tip['title'] as String, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              const SizedBox(height: 4),
                              Text(
                                tip['content'] as String,
                                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildConversionBanners(ThemeData theme) {
    final banners = [
      {"title": "Want a personalized meal plan?", "sub": "Create your free profile to generate plans tailored to your conditions.", "btn": "Plan Now"},
      {"title": "Track your nutrition over time.", "sub": "Monitor weight progress, daily hydration, and calorie metrics.", "btn": "Start Tracking"},
      {"title": "Get AI-powered diet plans.", "sub": "Formulate dynamic menus taking account of multiple symptoms.", "btn": "Unlock AI"},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Unlock Personalized Features", style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        SizedBox(
          height: 175,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: banners.length,
            itemBuilder: (context, index) {
              final banner = banners[index];
              return Container(
                width: 280,
                margin: const EdgeInsets.only(right: 12),
                child: Card(
                  elevation: 2,
                  color: theme.primaryColor.withValues(alpha: 0.05),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: theme.primaryColor.withValues(alpha: 0.2)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          banner['title']!,
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: theme.primaryColor),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          banner['sub']!,
                          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.bottomRight,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              minimumSize: Size.zero,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: () {
                              showAuthRequiredDialog(context);
                            },
                            child: Text(banner['btn']!, style: const TextStyle(fontSize: 11)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResultsView(ThemeData theme) {
    if (_isSearching) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_localDiseases.isEmpty && _localFoods.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_off, size: 50, color: Colors.grey[400]),
              const SizedBox(height: 12),
              const Text("No diseases or foods match your search query."),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        if (_localDiseases.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              "Matching Diseases (${_localDiseases.length})",
              style: theme.textTheme.titleMedium?.copyWith(color: const Color(0xFF0284C7)),
            ),
          ),
          ..._localDiseases.map((d) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE0F2FE),
                child: Icon(Icons.medical_services, color: Color(0xFF0284C7)),
              ),
              title: Text(d['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(d['description'], maxLines: 2, overflow: TextOverflow.ellipsis),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => DiseaseDetailScreen(diseaseId: d['id'])),
                );
              },
            ),
          )),
          const SizedBox(height: 16),
        ],

        if (_localFoods.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              "Matching Foods (${_localFoods.length})",
              style: theme.textTheme.titleMedium?.copyWith(color: const Color(0xFF0D9488)),
            ),
          ),
          ..._localFoods.map((f) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFCCFBF1),
                child: Icon(Icons.restaurant, color: Color(0xFF0D9488)),
              ),
              title: Text(f['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text("${double.tryParse(f['calories'].toString())?.toInt() ?? 0} kcal • ${f['serving_size']}"),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => FoodDetailScreen(foodId: f['id'])),
                );
              },
            ),
          )),
        ],
      ],
    );
  }
}

