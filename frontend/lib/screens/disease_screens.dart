import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/diet_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_modal.dart';

// ==========================================
// DISEASE SEARCH SCREEN
// ==========================================
class DiseaseSearchScreen extends StatefulWidget {
  final String? initialSearch;
  const DiseaseSearchScreen({super.key, this.initialSearch});

  @override
  State<DiseaseSearchScreen> createState() => _DiseaseSearchScreenState();
}

class _DiseaseSearchScreenState extends State<DiseaseSearchScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initialSearch != null) {
      _searchController.text = widget.initialSearch!;
    }
    Future.microtask(() {
      if (!mounted) return;
      Provider.of<DietProvider>(context, listen: false).fetchDiseases(search: widget.initialSearch);
    });
  }

  @override
  void didUpdateWidget(covariant DiseaseSearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSearch != oldWidget.initialSearch) {
      if (widget.initialSearch != null) {
        _searchController.text = widget.initialSearch!;
      } else {
        _searchController.clear();
      }
      Provider.of<DietProvider>(context, listen: false).fetchDiseases(search: widget.initialSearch);
    }
  }

  void _onSearchChanged() {
    Provider.of<DietProvider>(context, listen: false)
        .fetchDiseases(search: _searchController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final dietProvider = Provider.of<DietProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Disease Database"),
      ),
      body: Column(
        children: [
          // Search Field
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Search diseases (e.g. Diabetes, Hypertension...)",
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged();
                        },
                      )
                    : null,
              ),
              onChanged: (val) => _onSearchChanged(),
            ),
          ),
          
          // List
          Expanded(
            child: dietProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : dietProvider.diseases.isEmpty
                    ? const Center(child: Text("No diseases found matching your search."))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: dietProvider.diseases.length,
                        itemBuilder: (context, index) {
                          final item = dietProvider.diseases[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: Color(0xFFE0F2FE), // Light sky blue
                                child: Icon(Icons.medical_services, color: Color(0xFF0284C7)),
                              ),
                              title: Text(
                                item['name'],
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                item['description'],
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => DiseaseDetailScreen(diseaseId: item['id']),
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// DISEASE DETAIL SCREEN
// ==========================================
class DiseaseDetailScreen extends StatefulWidget {
  final int diseaseId;
  const DiseaseDetailScreen({super.key, required this.diseaseId});

  @override
  State<DiseaseDetailScreen> createState() => _DiseaseDetailScreenState();
}

class _DiseaseDetailScreenState extends State<DiseaseDetailScreen> {
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      Provider.of<DietProvider>(context, listen: false).fetchDiseaseDetail(widget.diseaseId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final dietProvider = Provider.of<DietProvider>(context);
    final theme = Theme.of(context);
    final disease = dietProvider.selectedDisease;

    return Scaffold(
      appBar: AppBar(
        title: Text(disease != null ? disease['name'] : "Loading Details..."),
        actions: [
          if (disease != null)
            IconButton(
              icon: Icon(
                _isFavorite ? Icons.favorite : Icons.favorite_border,
                color: _isFavorite ? Colors.red : null,
              ),
              onPressed: () {
                final auth = Provider.of<AuthProvider>(context, listen: false);
                if (!auth.isAuthenticated) {
                  showAuthRequiredDialog(context);
                } else {
                  setState(() {
                    _isFavorite = !_isFavorite;
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_isFavorite ? "Added to Favorites!" : "Removed from Favorites!"),
                      backgroundColor: _isFavorite ? Colors.green : Colors.grey[700],
                      duration: const Duration(seconds: 1),
                    ),
                  );
                }
              },
            ),
        ],
      ),
      body: dietProvider.isLoading || disease == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Disease Header Title
                  Text(disease['name'], style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(disease['description'], style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 20),
                  
                  // Diagnostic properties
                  _buildSectionCard(
                    theme,
                    title: "Causes & Etiology",
                    content: disease['causes'] ?? "Information not supplied.",
                    icon: Icons.biotech,
                    iconColor: Colors.blue,
                  ),
                  const SizedBox(height: 12),
                  
                  _buildSectionCard(
                    theme,
                    title: "Common Symptoms",
                    content: disease['symptoms'] ?? "Information not supplied.",
                    icon: Icons.psychology_alt,
                    iconColor: Colors.orange,
                  ),
                  const SizedBox(height: 12),
                  
                  _buildSectionCard(
                    theme,
                    title: "Clinical Risk Factors",
                    content: disease['risk_factors'] ?? "Information not supplied.",
                    icon: Icons.warning_amber,
                    iconColor: Colors.red,
                  ),
                  const SizedBox(height: 12),
                  
                  _buildSectionCard(
                    theme,
                    title: "Prevention Guidelines",
                    content: disease['prevention'] ?? "Information not supplied.",
                    icon: Icons.shield,
                    iconColor: Colors.green,
                  ),
                  const SizedBox(height: 20),

                  // Nutritional Guidelines
                  Text("Nutritional Guidelines", style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Card(
                    color: theme.colorScheme.primary.withValues(alpha: 0.05),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: theme.primaryColor.withValues(alpha: 0.2)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.restaurant, color: theme.primaryColor),
                              const SizedBox(width: 8),
                              const Text("Dietary Advice", style: TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(disease['nutritional_guidelines'] ?? "Maintain standard diet."),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Recommended & Avoid grids
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Recommended
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Recommended",
                              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 16),
                            ),
                            const SizedBox(height: 8),
                            ..._buildFoodChips(disease['recommended_foods'], Colors.green),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Avoid
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Strictly Avoid",
                              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 16),
                            ),
                            const SizedBox(height: 8),
                            ..._buildFoodChips(disease['avoid_foods'], Colors.red),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // References
                  if (disease['references_info'] != null) ...[
                    const Divider(),
                    Text("Clinical References:", style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(disease['references_info'], style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildSectionCard(
    ThemeData theme, {
    required String title,
    required String content,
    required IconData icon,
    required Color iconColor,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: iconColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(content, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildFoodChips(dynamic foodsList, Color color) {
    if (foodsList == null) return [const Text("None specified")];
    List<dynamic> items = [];
    if (foodsList is List) {
      items = foodsList;
    } else if (foodsList is String) {
      try {
        final decoded = jsonDecode(foodsList);
        if (decoded is List) {
          items = decoded;
        } else {
          items = foodsList.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
        }
      } catch (_) {
        items = foodsList.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
      }
    } else {
      items = [foodsList.toString()];
    }
    
    if (items.isEmpty) return [const Text("None specified")];

    return items.map((f) => Card(
      color: color.withValues(alpha: 0.08),
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: color.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(Icons.check_circle_outline, size: 16, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                f.toString(),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
              ),
            ),
          ],
        ),
      ),
    )).toList();
  }
}
