import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/ai_diet_provider.dart';
import '../services/api_service.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onGuestContinue;
  const ProfileScreen({super.key, this.onGuestContinue});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _initialized = false;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  String _dietPref = "NONE";
  String _activityLevel = "MODERATELY_ACTIVE";

  final List<String> _dietPrefs = [
    "NONE",
    "VEGETARIAN",
    "VEGAN",
    "KETO",
    "LOW_CARB",
    "HIGH_PROTEIN",
    "MEDITERRANEAN",
    "GLUTEN_FREE"
  ];

  final List<String> _activityLevels = [
    "SEDENTARY",
    "LIGHTLY_ACTIVE",
    "MODERATELY_ACTIVE",
    "VERY_ACTIVE",
    "SUPER_ACTIVE"
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final profile = Provider.of<AuthProvider>(context, listen: false).userProfile;
    if (profile != null) {
      _populateFields(profile);
    }
  }

  void _populateFields(Map<String, dynamic> profile) {
    if (_initialized) return;
    _nameController.text = profile['full_name'] ?? '';
    _phoneController.text = profile['phone_number'] ?? '';
    _heightController.text = profile['height']?.toString() ?? '';
    _weightController.text = profile['weight']?.toString() ?? '';
    // Guard against legacy/unknown enum values from DB
    final rawDiet = (profile['dietary_preference'] ?? "NONE").toString().toUpperCase();
    _dietPref = _dietPrefs.contains(rawDiet) ? rawDiet : "NONE";
    final rawActivity = (profile['activity_level'] ?? "MODERATELY_ACTIVE").toString().toUpperCase();
    _activityLevel = _activityLevels.contains(rawActivity) ? rawActivity : "MODERATELY_ACTIVE";
    _initialized = true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _save() async {
    if (_formKey.currentState!.validate()) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final fields = {
        'full_name': _nameController.text.trim(),
        'phone_number': _phoneController.text.trim().isNotEmpty ? _phoneController.text.trim() : null,
        'height': double.tryParse(_heightController.text),
        'weight': double.tryParse(_weightController.text),
        'dietary_preference': _dietPref,
        'activity_level': _activityLevel,
      };

      if (_passwordController.text.isNotEmpty) {
        fields['password'] = _passwordController.text;
      }

      final success = await auth.updateProfile(fields);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profile updated successfully!"), backgroundColor: Colors.green),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final theme = Theme.of(context);
    final profile = auth.userProfile;

    if (!auth.isAuthenticated) {
      return Scaffold(
        appBar: AppBar(
          title: const Text("Guest Profile"),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 450),
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Guest Mode Icon
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: theme.primaryColor.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.account_circle,
                            size: 60,
                            color: theme.primaryColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        "Guest Mode",
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "You are currently exploring Nutria as a guest.",
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 16),
                      Text(
                        "Benefits of Creating an Account:",
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...[
                        "Personalized Meal Plans",
                        "Health Tracking & Metrics Logs",
                        "Saved Favorites (Foods & Diseases)",
                        "Personalized PDF Reports",
                        "Target Nutrition Recommendations",
                      ].map((benefit) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.check_circle, size: 18, color: theme.primaryColor),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                benefit,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      )),
                      const SizedBox(height: 32),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pushNamed(context, '/register');
                        },
                        child: const Text("Create Account"),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: theme.primaryColor),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pushNamed(context, '/login');
                        },
                        child: Text(
                          "Login",
                          style: TextStyle(
                            color: theme.primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (widget.onGuestContinue != null) ...[
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: widget.onGuestContinue,
                          child: Text(
                            "Continue as Guest",
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (profile != null) {
      _populateFields(profile);
    }

    if (profile == null) {
      if (auth.isLoading) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      }
      return Scaffold(
        appBar: AppBar(
          title: const Text("My Profile"),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.cloud_off, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                Text(
                  auth.errorMessage ?? "Unable to load profile data",
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                const Text(
                  "Please ensure the backend server is running.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () => auth.fetchProfile(),
                  icon: const Icon(Icons.refresh),
                  label: const Text("Retry"),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => auth.logout(),
                  child: const Text("Logout"),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Profile"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Profile Icon Header
                  Center(
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundColor: theme.primaryColor.withValues(alpha: 0.1),
                          child: Icon(Icons.person, size: 50, color: theme.primaryColor),
                        ),
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: theme.primaryColor,
                          child: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Inputs
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: "Full Name", prefixIcon: Icon(Icons.person)),
                    validator: (val) => val == null || val.isEmpty ? "Name cannot be empty" : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(labelText: "Phone Number", prefixIcon: Icon(Icons.phone)),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _heightController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: "Height (cm)"),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _weightController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: "Weight (kg)"),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    key: ValueKey(_dietPref),
                    initialValue: _dietPrefs.contains(_dietPref) ? _dietPref : _dietPrefs.first,
                    decoration: const InputDecoration(labelText: "Dietary Preference"),
                    items: _dietPrefs.map((pref) => DropdownMenuItem(value: pref, child: Text(pref.replaceAll('_', ' ')))).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _dietPref = val);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    key: ValueKey(_activityLevel),
                    initialValue: _activityLevels.contains(_activityLevel) ? _activityLevel : _activityLevels.first,
                    decoration: const InputDecoration(labelText: "Activity Level"),
                    items: _activityLevels.map((lvl) => DropdownMenuItem(value: lvl, child: Text(lvl.replaceAll('_', ' ')))).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _activityLevel = val);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: "Update Password (Optional)", prefixIcon: Icon(Icons.lock)),
                  ),
                  const SizedBox(height: 24),

                  // Save
                  auth.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _save,
                            child: const Text("Save Changes"),
                          ),
                        ),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),

                  // History Menu Item
                  Card(
                    elevation: 1,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: Colors.grey.withValues(alpha: 0.15)),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: theme.primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.history, color: theme.primaryColor, size: 24),
                      ),
                      title: const Text(
                        "History",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      subtitle: const Text("View your saved diet plans"),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        Navigator.pushNamed(context, '/history');
                      },
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Data Export Actions
                  Text("Data Export Actions", style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  const Text("Export your medical tracking logs as tables:"),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () {
                      // CSV Download link
                      final csvUrl = "${ApiService.baseUrl}/reports/csv";
                      _showCsvPrompt(csvUrl);
                    },
                    icon: const Icon(Icons.file_download, color: Colors.blue),
                    label: const Text("Export Tracking Logs as CSV"),
                  ),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),

                  // Logout Action
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      final diet = Provider.of<AIDietProvider>(context, listen: false);
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text("Logout"),
                          content: const Text("Are you sure you want to logout?"),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text("Cancel"),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text("Logout", style: TextStyle(color: Colors.red)),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        diet.clearHistory();
                        await auth.logout();
                      }
                    },
                    icon: const Icon(Icons.logout, color: Colors.red),
                    label: const Text("Logout"),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showCsvPrompt(String url) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Export CSV"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Your CSV file containing weight & hydration logs is ready to download."),
            const SizedBox(height: 12),
            SelectableText(url, style: const TextStyle(color: Colors.blue, fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
        ],
      ),
    );
  }
}
