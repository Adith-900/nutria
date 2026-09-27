import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/admin_provider.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final _csvTextController = TextEditingController(
    text: "name,category,calories,protein,carbohydrates,fat,serving_size\n"
        "Grapefruit,FRUITS,42,0.8,11,0.1,1 medium\n"
        "Sweet Potato,VEGETABLES,86,1.6,20,0.1,100g\n"
        "Lentils,GRAINS,116,9.0,20,0.4,100g cooked"
  );

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final admin = Provider.of<AdminProvider>(context, listen: false);
      admin.fetchAnalytics();
      admin.fetchUsers();
    });
  }

  void _triggerRetrain() async {
    final admin = Provider.of<AdminProvider>(context, listen: false);
    final success = await admin.retrainModel();
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Model retrained successfully!"), backgroundColor: Colors.green),
      );
    }
  }

  void _uploadCsvContent() async {
    final admin = Provider.of<AdminProvider>(context, listen: false);
    final content = _csvTextController.text.trim();
    if (content.isEmpty) return;

    final bytes = utf8.encode(content);
    final success = await admin.uploadFoodDataset(bytes, "food_update.csv");
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Dataset uploaded and parsed successfully!"), backgroundColor: Colors.green),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(admin.errorMessage ?? "Failed to upload"), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminProvider = Provider.of<AdminProvider>(context);
    final theme = Theme.of(context);
    final stats = adminProvider.analytics;

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Admin Dashboard"),
          bottom: const TabBar(
            indicatorColor: Color(0xFF0D9488),
            labelColor: Color(0xFF0D9488),
            unselectedLabelColor: Colors.grey,
            tabs: [
              Tab(icon: Icon(Icons.analytics), text: "Analytics"),
              Tab(icon: Icon(Icons.people), text: "Users"),
              Tab(icon: Icon(Icons.upload_file), text: "Upload Dataset"),
              Tab(icon: Icon(Icons.psychology), text: "ML Models"),
            ],
          ),
        ),
        body: adminProvider.isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  // Tab 1: Analytics
                  _buildAnalyticsTab(stats, theme),
                  // Tab 2: Users List
                  _buildUsersTab(adminProvider, theme),
                  // Tab 3: Dataset Upload
                  _buildDatasetTab(theme),
                  // Tab 4: ML Retraining
                  _buildMLModelsTab(stats, theme),
                ],
              ),
      ),
    );
  }

  // Analytics View
  Widget _buildAnalyticsTab(Map<String, dynamic> stats, ThemeData theme) {
    final activeCount = stats['active_users'] ?? 0;
    final accuracy = stats['recommendation_accuracy'] ?? 0.0;
    final diseases = stats['most_searched_diseases'] as List? ?? [];
    final foods = stats['popular_foods'] as List? ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  "Active Platform Users",
                  "$activeCount",
                  Icons.supervised_user_circle,
                  Colors.teal,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  "Recommendation Accuracy",
                  "$accuracy%",
                  Icons.task_alt,
                  Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          Text("Most Searched Diseases", style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: diseases.length,
              itemBuilder: (context, index) {
                final d = diseases[index];
                return ListTile(
                  leading: CircleAvatar(child: Text("${index + 1}")),
                  title: Text(d['name']),
                  trailing: Text(
                    "${d['count']} counts",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),

          Text("Popular Selections (Ranked)", style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: foods.length,
              itemBuilder: (context, index) {
                final f = foods[index];
                return ListTile(
                  leading: const Icon(Icons.fastfood, color: Colors.amber),
                  title: Text(f['name']),
                  trailing: Text(
                    "${f['count']} hits",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Users management View
  Widget _buildUsersTab(AdminProvider adminProvider, ThemeData theme) {
    final users = adminProvider.users;

    if (users.isEmpty) {
      return const Center(child: Text("No users registered."));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width - 32),
          child: DataTable(
            columns: const [
              DataColumn(label: Text("Name")),
              DataColumn(label: Text("Email")),
              DataColumn(label: Text("Role")),
              DataColumn(label: Text("Status")),
              DataColumn(label: Text("Actions")),
            ],
            rows: users.map((u) {
              final isActive = u['is_active'] == true;
              final isAdmin = u['is_admin'] == true;
              return DataRow(
                cells: [
                  DataCell(Text(u['full_name'] ?? 'User')),
                  DataCell(ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 180),
                    child: Text(u['email'] ?? '', overflow: TextOverflow.ellipsis),
                  )),
                  DataCell(Text(isAdmin ? "Admin" : "User")),
                  DataCell(Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(isActive ? "Active" : "Suspended", style: const TextStyle(fontSize: 11)),
                    backgroundColor: isActive ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
                  )),
                  DataCell(
                    isAdmin
                        ? const Text("-")
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  isActive ? Icons.block : Icons.check_circle_outline,
                                  color: isActive ? Colors.orange : Colors.green,
                                  size: 20,
                                ),
                                tooltip: isActive ? "Suspend User" : "Activate User",
                                onPressed: () {
                                  adminProvider.toggleUserSuspension(u['id']);
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                                tooltip: "Delete User",
                                onPressed: () {
                                  _confirmDeleteUser(context, adminProvider, u['id'], u['full_name'] ?? 'User');
                                },
                              ),
                            ],
                          ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  // Dataset Upload CSV View
  Widget _buildDatasetTab(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text("CSV Food Dataset Importer", style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text(
            "Copy-paste or format food records in CSV template. "
            "Columns required: name, category, calories, protein, carbohydrates, fat, serving_size. "
            "Optionally include fiber, sugar, sodium, potassium.",
            style: TextStyle(fontSize: 13, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _csvTextController,
            maxLines: 8,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: "CSV Payload",
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _uploadCsvContent,
              icon: const Icon(Icons.cloud_upload),
              label: const Text("Process CSV and Update Database"),
            ),
          ),
        ],
      ),
    );
  }

  // Retrain view
  Widget _buildMLModelsTab(Map<String, dynamic> stats, ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text("Recommendation Models Control Panel", style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            "Nutria content-based models score foods by evaluating user clinical guidelines. "
            "When new dataset rows are imported or disease rules modified, trigger a retrain script to rebuild scoring models.",
            style: TextStyle(fontSize: 13, color: Colors.grey[600]),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0D9488).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.memory, size: 28, color: Color(0xFF0D9488)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Content-Based ML Engine",
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "Accuracy: ${stats['recommendation_accuracy'] ?? '95.8'}%",
                              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: _triggerRetrain,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text("Retrain Model"),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 16.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: color.withValues(alpha: 0.1),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteUser(BuildContext context, AdminProvider admin, int userId, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete User"),
        content: Text("Are you sure you want to permanently delete $name's account? This action is irreversible."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              admin.deleteUser(userId);
              Navigator.pop(context);
            },
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }
}
