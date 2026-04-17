import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/emergency_call_service.dart';
import '../../providers/app_state.dart';
import '../../utils/app_theme.dart';
import '../../utils/food_database.dart';
import '../../models/models.dart';
import 'package:permission_handler/permission_handler.dart';

class FoodSafetyScreen extends StatefulWidget {
  const FoodSafetyScreen({super.key});
  @override
  State<FoodSafetyScreen> createState() => _FoodSafetyScreenState();
}

class _FoodSafetyScreenState extends State<FoodSafetyScreen> {
  final _searchController = TextEditingController();
  List<FoodItem> _results = [];
  String _selectedCategory = '';
  bool _showEmergencyOverlay = false;
  String _emergencyFoodName = '';
  String _emergencyContactName = '';
  String _emergencyContactPhone = '';

  @override
  void initState() {
    super.initState();
    _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    await Permission.phone.request();
  }

  Timer? _countdownTimer;
  int _countdown = 3;
  bool _callInitiated = false;

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _countdown = 3;
    _callInitiated = false;
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdown > 1) {
        setState(() => _countdown--);
      } else {
        timer.cancel();
        if (!_callInitiated) {
          _callInitiated = true;
          _triggerDirectCall();
        }
      }
    });
  }

  void _triggerDirectCall() async {
    if (!mounted) return;
    final appState = context.read<AppState>();
    final primary =
        appState.emergencyContacts.where((c) => c.isPrimary).toList();
    if (primary.isNotEmpty) {
      await EmergencyCallService.instance.makeDirectCall(primary.first.phone);
    } else {
      await EmergencyCallService.instance.makeDirectCall('911');
    }
  }

  void _hideEmergencyOverlay() {
    _countdownTimer?.cancel();
    setState(() => _showEmergencyOverlay = false);
  }

  final List<Map<String, dynamic>> _categories = [
    {'icon': Icons.wb_sunny, 'label': 'Indian Breakfast'},
    {'icon': Icons.rice_bowl, 'label': 'Indian Lunch'},
    {'icon': Icons.restaurant_menu, 'label': 'Indian Snacks'},
    {'icon': Icons.dinner_dining, 'label': 'Indian Dinner'},
    {'icon': Icons.local_cafe, 'label': 'Indian Beverage'},
    {'icon': Icons.local_drink, 'label': 'Dairy'},
    {'icon': Icons.grain, 'label': 'Grain'},
    {'icon': Icons.apple, 'label': 'Fruit'},
    {'icon': Icons.set_meal, 'label': 'Meat'},
    {'icon': Icons.eco, 'label': 'Vegetable'},
    {'icon': Icons.fastfood, 'label': 'Fast Food'},
    {'icon': Icons.water_drop, 'label': 'Beverage'},
    {'icon': Icons.egg, 'label': 'Protein'},
    {'icon': Icons.spa, 'label': 'Spice'},
    {'icon': Icons.local_florist, 'label': 'Natural'},
    {'icon': Icons.sailing, 'label': 'Seafood'},
    {'icon': Icons.filter_vintage, 'label': 'Nuts'},
  ];

  void _search(String query) {
    setState(() {
      _selectedCategory = '';
      _results = FoodDatabase.search(query);
    });
  }

  void _filterCategory(String category) {
    setState(() {
      _selectedCategory = category;
      _searchController.clear();
      _results = FoodDatabase.getByCategory(category);
    });
  }

  Color _riskColor(String risk) {
    switch (risk) {
      case 'Safe': return AppColors.primaryGreen;
      case 'Low': return AppColors.primaryBlue;
      case 'Medium': return AppColors.warningYellow;
      case 'High': return AppColors.emergencyRed;
      default: return AppColors.secondaryText;
    }
  }

  IconData _riskIcon(String risk) {
    switch (risk) {
      case 'Safe': return Icons.check_circle;
      case 'Low': return Icons.info;
      case 'Medium': return Icons.warning;
      case 'High': return Icons.dangerous;
      default: return Icons.help;
    }
  }

  void _logFood(FoodItem food) {
    final appState = context.read<AppState>();
    appState.addFoodLog(FoodLog(
      userId: appState.currentUser!.id!,
      date: DateTime.now().toIso8601String(),
      foodName: food.name,
      riskLevel: food.riskLevel,
    ));

    if (food.riskLevel == 'High') {
      // Show full-screen red emergency overlay instead of navigating away
      final primaryContacts = appState.emergencyContacts.where((c) => c.isPrimary).toList();
      if (primaryContacts.isNotEmpty) {
        setState(() {
          _showEmergencyOverlay = true;
          _emergencyFoodName = food.name;
          _emergencyContactName = primaryContacts.first.name;
          _emergencyContactPhone = primaryContacts.first.phone;
          _startCountdown();
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('WARNING: ${food.name} is HIGH RISK! Set up emergency contacts for auto-alerts.'),
            backgroundColor: AppColors.emergencyRed,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${food.name} logged!'),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
    }
  }

  void _deleteFoodLog(int foodLogId) {
    final appState = context.read<AppState>();
    appState.removeFoodLog(foodLogId);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Food log removed'),
        backgroundColor: AppColors.secondaryText,
      ),
    );
  }

  Future<void> _callContact(String phone) async {
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Stack(
      children: [
        // Main Screen
        Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: Colors.transparent, elevation: 0,
            leading: IconButton(icon: const Icon(Icons.arrow_back, color: AppColors.darkText), onPressed: () => context.pop()),
            title: Text('Food Safety', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            centerTitle: true,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 8),
              Text('Check if foods are safe for asthma • ${FoodDatabase.foods.length} items', style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 16),
              // Search
              TextField(
                controller: _searchController,
                onChanged: _search,
                decoration: InputDecoration(
                  hintText: 'Search food (e.g. idli, biryani, samosa...)',
                  prefixIcon: const Icon(Icons.search, color: AppColors.secondaryText),
                  fillColor: Colors.white,
                  suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(icon: const Icon(Icons.clear), onPressed: () { _searchController.clear(); setState(() => _results = []); })
                    : null,
                ),
              ),
              const SizedBox(height: 16),
              // Categories
              SizedBox(height: 80, child: ListView.builder(
                scrollDirection: Axis.horizontal, itemCount: _categories.length,
                itemBuilder: (ctx, i) {
                  final cat = _categories[i];
                  final selected = _selectedCategory == cat['label'];
                  return GestureDetector(
                    onTap: () => _filterCategory(cat['label']),
                    child: Container(
                      width: 85, margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(color: selected ? AppColors.primaryGreen : Colors.white, borderRadius: BorderRadius.circular(16)),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(cat['icon'], color: selected ? Colors.white : AppColors.secondaryText, size: 24),
                        const SizedBox(height: 4),
                        Text(cat['label'], style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.secondaryText), textAlign: TextAlign.center, maxLines: 2),
                      ]),
                    ),
                  );
                },
              )),
              const SizedBox(height: 20),
              // Results
              if (_results.isNotEmpty) ...[
                Text('Results (${_results.length})', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                ..._results.map((food) => Container(
                  margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(food.name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                        Text(food.category, style: Theme.of(context).textTheme.bodySmall),
                      ])),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(color: _riskColor(food.riskLevel).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(_riskIcon(food.riskLevel), size: 14, color: _riskColor(food.riskLevel)),
                          const SizedBox(width: 4),
                          Text(food.riskLevel.toUpperCase(), style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: _riskColor(food.riskLevel))),
                        ])),
                    ]),
                    if (food.triggers.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text('Potential Triggers:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      Wrap(spacing: 6, runSpacing: 6, children: food.triggers.map((t) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: AppColors.lightRed, borderRadius: BorderRadius.circular(8)),
                        child: Text(t, style: const TextStyle(fontSize: 12, color: AppColors.emergencyRed)),
                      )).toList()),
                    ],
                    const SizedBox(height: 12),
                    Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppColors.paleGreen, borderRadius: BorderRadius.circular(12)),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Icon(Icons.lightbulb, color: AppColors.primaryGreen, size: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text(food.saferAlternative, style: const TextStyle(fontSize: 13, color: AppColors.darkText))),
                      ])),
                    const SizedBox(height: 12),
                    SizedBox(width: double.infinity, height: 40, child: OutlinedButton.icon(
                      onPressed: () => _logFood(food),
                      icon: const Icon(Icons.add, size: 18), label: const Text('Log This Food'),
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.primaryGreen, side: const BorderSide(color: AppColors.primaryGreen)),
                    )),
                  ]),
                )),
              ] else if (_searchController.text.isNotEmpty)
                Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(children: [
                  Icon(Icons.search_off, size: 48, color: AppColors.tertiaryText),
                  const SizedBox(height: 12),
                  Text('No results found', style: Theme.of(context).textTheme.bodyMedium),
                ]))),
              // Food Log with delete buttons
              if (appState.foodLogs.isNotEmpty) ...[
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Today's Log", style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    Text('${appState.foodLogs.length} items', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
                const SizedBox(height: 8),
                ...appState.foodLogs.take(10).map((f) => Dismissible(
                  key: Key('food_log_${f.id}'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    margin: const EdgeInsets.only(bottom: 6),
                    decoration: BoxDecoration(color: AppColors.emergencyRed, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) {
                    if (f.id != null) {
                      _deleteFoodLog(f.id!);
                    }
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 6), padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                    child: Row(children: [
                      Icon(Icons.restaurant, color: _riskColor(f.riskLevel), size: 20),
                      const SizedBox(width: 12),
                      Expanded(child: Text(f.foodName, style: const TextStyle(fontWeight: FontWeight.w600))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: _riskColor(f.riskLevel).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                        child: Text(f.riskLevel, style: TextStyle(color: _riskColor(f.riskLevel), fontWeight: FontWeight.w600, fontSize: 12)),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () {
                          if (f.id != null) {
                            _deleteFoodLog(f.id!);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.lightRed,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.delete_outline, color: AppColors.emergencyRed, size: 18),
                        ),
                      ),
                    ]),
                  ),
                )),
                const SizedBox(height: 4),
                Center(child: Text('← Swipe left to delete', style: TextStyle(fontSize: 11, color: Colors.grey.shade400))),
              ],
              const SizedBox(height: 32),
            ]),
          ),
        ),

        // Full-screen Emergency Overlay
        if (_showEmergencyOverlay)
          _buildEmergencyOverlay(),
      ],
    );
  }

  Widget _buildEmergencyOverlay() {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFF0000), Color(0xFFCC0000), Color(0xFF990000)],
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Close button
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: GestureDetector(
                    onTap: _hideEmergencyOverlay,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close, color: Colors.white, size: 24),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              // Warning icon pulsing
              const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 80),
              const SizedBox(height: 16),
              const Text(
                'HIGH RISK FOOD ALERT',
                style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 1),
              ),
              const SizedBox(height: 12),
              Text(
                '"$_emergencyFoodName" has HIGH asthma risk!',
                style: const TextStyle(color: Colors.white70, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  'This food may trigger severe asthma symptoms. Monitor your breathing carefully.',
                  style: TextStyle(color: Colors.white60, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 30),
              if (!_callInitiated)
                Text(
                  _emergencyContactName.isNotEmpty
                      ? 'Calling $_emergencyContactName in $_countdown...'
                      : 'Auto-calling 911 in $_countdown...',
                  style: const TextStyle(color: Colors.amber, fontSize: 18, fontWeight: FontWeight.w800),
                ),
              const SizedBox(height: 10),
              // Big call button
              GestureDetector(
                onTap: () {
                  _countdownTimer?.cancel();
                  _triggerDirectCall();
                },
                child: Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 30, spreadRadius: 5),
                    ],
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.call, color: Color(0xFFFF0000), size: 56),
                      SizedBox(height: 4),
                      Text('CALL NOW', style: TextStyle(color: Color(0xFFFF0000), fontWeight: FontWeight.w900, fontSize: 14)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _emergencyContactName.isNotEmpty
                    ? 'Call $_emergencyContactName'
                    : 'Call 911',
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              // Dismiss button
              Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: GestureDetector(
                  onTap: _hideEmergencyOverlay,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 2),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Text(
                      'I\'M OKAY - DISMISS',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
