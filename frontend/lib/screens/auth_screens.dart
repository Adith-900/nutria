import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';

// ==========================================
// LOGIN SCREEN
// ==========================================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final success = await authProvider.login(
        _emailController.text.trim(),
        _passwordController.text,
      );

      if (success && mounted) {
        Navigator.pushReplacementNamed(context, '/home');
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(authProvider.errorMessage ?? "Login failed"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset(
                        'android/app/assets/logo.png',
                        height: 70,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "Welcome to Nutria",
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Sign in to track your personalized nutrition plan",
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  
                  // Email
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: "Email Address",
                      prefixIcon: Icon(Icons.email),
                    ),
                    validator: (val) =>
                        val == null || !val.contains('@') ? "Enter a valid email" : null,
                  ),
                  const SizedBox(height: 16),
                  
                  // Password
                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: "Password",
                      prefixIcon: Icon(Icons.lock),
                    ),
                    validator: (val) =>
                        val == null || val.length < 6 ? "Password must be at least 6 characters" : null,
                  ),
                  const SizedBox(height: 24),
                  
                  // Submit
                  authProvider.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _submit,
                            child: const Text("Sign In"),
                          ),
                        ),
                  const SizedBox(height: 16),
                  
                  // Register Toggle
                  TextButton(
                    onPressed: () {
                      Navigator.pushNamed(context, '/register');
                    },
                    child: const Text("Don't have an account? Sign Up"),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// REGISTER ONBOARDING SCREEN
// ==========================================
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  // Form parameters
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  String _gender = "MALE";
  DateTime? _dob;
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  
  String _activityLevel = "MODERATELY_ACTIVE";
  String _dietPref = "NONE";
  final List<String> _selectedDiseases = [];

  final List<String> _activityLevels = [
    "SEDENTARY",
    "LIGHTLY_ACTIVE",
    "MODERATELY_ACTIVE",
    "VERY_ACTIVE",
    "SUPER_ACTIVE"
  ];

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

  final List<String> _diseases = [
    "Diabetes",
    "Hypertension",
    "Obesity",
    "Kidney Disease",
    "Heart Disease",
    "Fatty Liver",
    "PCOS",
    "Thyroid Disorders",
    "Anemia",
    "Arthritis"
  ];

  void _nextPage() {
    if (_currentPage < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeIn,
      );
    } else {
      _register();
    }
  }

  void _prevPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeIn,
      );
    }
  }

  void _register() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final height = double.tryParse(_heightController.text) ?? 170.0;
    final weight = double.tryParse(_weightController.text) ?? 70.0;

    final success = await authProvider.register(
      email: email,
      password: password,
      fullName: name,
      phone: phone.isNotEmpty ? phone : null,
      gender: _gender,
      dob: _dob,
      height: height,
      weight: weight,
      activityLevel: _activityLevel,
      dietPref: _dietPref,
      conditions: _selectedDiseases,
    );

    if (success && mounted) {
      Navigator.pushReplacementNamed(context, '/home');
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authProvider.errorMessage ?? "Registration failed"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text("Create Account (${_currentPage + 1}/4)"),
        leading: _currentPage > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _prevPage,
              )
            : null,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450),
          child: PageView(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            onPageChanged: (page) {
              setState(() {
                _currentPage = page;
              });
            },
            children: [
              // Page 1: Credentials
              _buildCredentialsPage(theme),
              // Page 2: Body Metrics
              _buildMetricsPage(theme),
              // Page 3: Preferences
              _buildPreferencesPage(theme),
              // Page 4: Diseases Selection
              _buildDiseasesPage(theme),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (_currentPage > 0)
                TextButton(
                  onPressed: _prevPage,
                  child: const Text("Back"),
                )
              else
                const SizedBox.shrink(),
              authProvider.isLoading
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(120, 50),
                      ),
                      onPressed: _nextPage,
                      child: Text(_currentPage == 3 ? "Complete" : "Next"),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  // Credential Subform
  Widget _buildCredentialsPage(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text("Basic Information", style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text("Enter your credentials and contact info."),
          const SizedBox(height: 24),
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: "Full Name", prefixIcon: Icon(Icons.person)),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: "Email Address", prefixIcon: Icon(Icons.email)),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            obscureText: true,
            decoration: const InputDecoration(labelText: "Password", prefixIcon: Icon(Icons.lock)),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: "Phone Number (Optional)", prefixIcon: Icon(Icons.phone)),
          ),
        ],
      ),
    );
  }

  // Physical Metrics Subform
  Widget _buildMetricsPage(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text("Body Metrics", style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text("We use these parameters to calculate BMI, BMR, and hydration targets."),
          const SizedBox(height: 24),
          
          // Gender Selector
          Row(
            children: [
              const Text("Gender: "),
              const SizedBox(width: 20),
              ChoiceChip(
                label: const Text("Male"),
                selected: _gender == "MALE",
                onSelected: (val) => setState(() => _gender = "MALE"),
              ),
              const SizedBox(width: 12),
              ChoiceChip(
                label: const Text("Female"),
                selected: _gender == "FEMALE",
                onSelected: (val) => setState(() => _gender = "FEMALE"),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          // DOB Selection
          OutlinedButton.icon(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: DateTime.now().subtract(const Duration(days: 365 * 25)),
                firstDate: DateTime(1920),
                lastDate: DateTime.now(),
              );
              if (picked != null) {
                setState(() => _dob = picked);
              }
            },
            icon: const Icon(Icons.calendar_today),
            label: Text(_dob == null ? "Select Date of Birth" : "DOB: ${DateFormat('yyyy-MM-dd').format(_dob!)}"),
          ),
          const SizedBox(height: 20),
          
          TextFormField(
            controller: _heightController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: "Height (cm)", prefixIcon: Icon(Icons.height)),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _weightController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: "Weight (kg)", prefixIcon: Icon(Icons.scale)),
          ),
        ],
      ),
    );
  }

  // Preferences Subform
  Widget _buildPreferencesPage(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text("Lifestyle Preferences", style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text("Match nutrition schedules with your daily routines."),
          const SizedBox(height: 24),
          
          // Activity Level
          DropdownButtonFormField<String>(
            initialValue: _activityLevel,
            decoration: const InputDecoration(labelText: "Activity Level"),
            items: _activityLevels
                .map((level) => DropdownMenuItem(
                      value: level,
                      child: Text(level.replaceAll('_', ' ')),
                    ))
                .toList(),
            onChanged: (val) => setState(() => _activityLevel = val!),
          ),
          const SizedBox(height: 20),
          
          // Dietary Preference
          DropdownButtonFormField<String>(
            initialValue: _dietPref,
            decoration: const InputDecoration(labelText: "Dietary Preference"),
            items: _dietPrefs
                .map((pref) => DropdownMenuItem(
                      value: pref,
                      child: Text(pref.replaceAll('_', ' ')),
                    ))
                .toList(),
            onChanged: (val) => setState(() => _dietPref = val!),
          ),
        ],
      ),
    );
  }

  // Diseases Subform
  Widget _buildDiseasesPage(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text("Disease Conditions", style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text("Select any conditions to restrict/recommend specific food options."),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _diseases.map((disease) {
              final isSelected = _selectedDiseases.contains(disease);
              return FilterChip(
                label: Text(disease),
                selected: isSelected,
                selectedColor: theme.primaryColor.withValues(alpha: 0.25),
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      _selectedDiseases.add(disease);
                    } else {
                      _selectedDiseases.remove(disease);
                    }
                  });
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
