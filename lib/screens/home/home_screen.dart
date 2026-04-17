import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import '../../providers/app_state.dart';
import '../../utils/app_theme.dart';
import '../../services/aqi_service.dart';
import '../emergency/aqi_emergency_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _aqiAlertShown = false;

  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AqiService.instance.fetchAqi();
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _checkAqiAlert(AqiService aqi) {
    final data = aqi.currentAqi;
    if (data != null && data.isHigh && !_aqiAlertShown) {
      _aqiAlertShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showAqiEmergency();
      });
    }
    if (data != null && !data.isHigh) {
      _aqiAlertShown = false;
    }
  }

  void _showAqiEmergency() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: false,
      builder: (_) => const FractionallySizedBox(
        heightFactor: 0.95,
        child: AqiEmergencyScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final aqi = context.watch<AqiService>();
    _checkAqiAlert(aqi);

    final user = appState.currentUser;
    final greeting = _now.hour < 12 ? 'Good Morning' : _now.hour < 17 ? 'Good Afternoon' : 'Good Evening';
    final dateStr = DateFormat('EEEE, MMMM d').format(_now);
    final timeStr = DateFormat('hh:mm:ss a').format(_now);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned(
            top: -100,
            right: -50,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primaryGreen.withValues(alpha: 0.08),
                    AppColors.background.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(dateStr, style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.w600, fontSize: 13)),
                          Text(timeStr, style: TextStyle(color: AppColors.primaryGreen, fontWeight: FontWeight.w800, fontSize: 12)),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text('$greeting, ', style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: AppColors.darkText, fontWeight: FontWeight.w500)),
                              Text(user?.name ?? "User", style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: AppColors.darkText, fontWeight: FontWeight.w900)),
                            ],
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () => GoRouter.of(context).go('/profile'),
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            image: DecorationImage(
                              image: NetworkImage('https://ui-avatars.com/api/?name=${user?.name ?? "User"}&background=10B981&color=fff'),
                              fit: BoxFit.cover,
                            ),
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, 4))],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  _AqiCard(
                    aqi: aqi,
                    onRefresh: () {
                      _aqiAlertShown = false;
                      AqiService.instance.fetchAqi();
                    },
                    onTapAlert: _showAqiEmergency,
                  ),
                  const SizedBox(height: 32),
                  const Text('Quick Actions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 18),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 4,
                    mainAxisSpacing: 20,
                    crossAxisSpacing: 12,
                    children: [
                      _QuickAction(icon: Icons.edit_note, label: 'Log', color: AppColors.primaryGreen, onTap: () => GoRouter.of(context).push('/symptoms')),
                      _QuickAction(icon: Icons.medication, label: 'Meds', color: AppColors.primaryBlue, onTap: () => GoRouter.of(context).push('/medications')),
                      _QuickAction(icon: Icons.air, label: 'Flow', color: const Color(0xFF6366F1), onTap: () => GoRouter.of(context).push('/peak-flow')),
                      _QuickAction(icon: Icons.mic, label: 'Voice', color: const Color(0xFFEC4899), onTap: () => GoRouter.of(context).push('/voice-check')),
                      _QuickAction(icon: Icons.folder_shared, label: 'Vault', color: AppColors.warningYellow, onTap: () => GoRouter.of(context).push('/vault')),
                      _QuickAction(icon: Icons.calendar_today, label: 'Team', color: const Color(0xFF8B5CF6), onTap: () => GoRouter.of(context).push('/appointments')),
                      _QuickAction(icon: Icons.fastfood, label: 'Food', color: AppColors.primaryGreen, onTap: () => GoRouter.of(context).push('/food-safety')),
                      _QuickAction(icon: Icons.settings, label: 'Settings', color: Colors.grey, onTap: () => GoRouter.of(context).push('/profile')),
                    ],
                  ),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Medical Vitals", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      TextButton(onPressed: () => GoRouter.of(context).push('/vault'), child: const Text('All Records', style: TextStyle(color: AppColors.primaryGreen, fontWeight: FontWeight.w700))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.grey.shade100),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 20, offset: const Offset(0, 8))],
                    ),
                    child: Column(
                      children: [
                        _VitalRow(
                          icon: Icons.air,
                          label: 'Peak Flow',
                          value: appState.peakFlows.isNotEmpty ? '${appState.peakFlows.first.reading}' : '--',
                          unit: 'L/min',
                          tag: appState.peakFlows.isNotEmpty ? appState.peakFlows.first.zone : 'N/A',
                          tagColor: appState.peakFlows.isNotEmpty && appState.peakFlows.first.zone == 'Green' ? AppColors.primaryGreen : AppColors.warningYellow,
                        ),
                        const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider(height: 1, thickness: 0.5)),
                        _VitalRow(
                          icon: Icons.health_and_safety,
                          label: 'Symptoms',
                          value: appState.symptoms.isNotEmpty ? '${appState.symptoms.first.severity}' : '0',
                          unit: '/10',
                          tag: appState.symptoms.isNotEmpty ? 'Active' : 'Stable',
                          tagColor: appState.symptoms.isNotEmpty ? AppColors.emergencyRed : AppColors.primaryGreen,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  _PulsingSosButton(onTap: () => GoRouter.of(context).push('/emergency')),
                  const SizedBox(height: 32),
                  const Text('Breathing Trend', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  Container(
                    height: 220,
                    padding: const EdgeInsets.fromLTRB(12, 24, 24, 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.grey.shade100),
                    ),
                    child: _buildChart(appState),
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChart(AppState appState) {
    final days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final peakData = appState.peakFlows.take(7).toList().reversed.toList();
    List<FlSpot> spots = [];
    for (int i = 0; i < 7; i++) {
      final val = i < peakData.length ? peakData[i].reading.toDouble() : (350 + (i * 5)).toDouble();
      spots.add(FlSpot(i.toDouble(), val));
    }
    return LineChart(LineChartData(
      minX: 0, maxX: 6, minY: 200, maxY: 500,
      gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: 100, getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.shade50, strokeWidth: 1)),
      titlesData: FlTitlesData(
        show: true,
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 100,
            reservedSize: 35,
            getTitlesWidget: (v, m) => Text(v.toInt().toString(), style: TextStyle(color: Colors.grey.shade400, fontSize: 10, fontWeight: FontWeight.w600)),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 1,
            getTitlesWidget: (value, meta) {
              final idx = value.toInt();
              if (idx < 0 || idx > 6) return const SizedBox();
              return Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(days[idx % 7], style: TextStyle(color: AppColors.darkText.withValues(alpha: 0.4), fontSize: 11, fontWeight: FontWeight.w800)),
              );
            },
          ),
        ),
      ),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          color: AppColors.primaryGreen,
          barWidth: 6,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(radius: 6, color: Colors.white, strokeWidth: 3, strokeColor: AppColors.primaryGreen),
          ),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.primaryGreen.withValues(alpha: 0.2), AppColors.primaryGreen.withValues(alpha: 0)],
            ),
          ),
        ),
      ],
    ));
  }
}

class _VitalRow extends StatelessWidget {
  final IconData icon;
  final String label, value, unit, tag;
  final Color tagColor;
  const _VitalRow({required this.icon, required this.label, required this.value, required this.unit, required this.tag, required this.tagColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(color: tagColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
          child: Icon(icon, color: tagColor, size: 24),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, height: 1)),
                const SizedBox(width: 4),
                Text(unit, style: TextStyle(color: Colors.grey.shade400, fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: tagColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(100)),
          child: Text(tag, style: TextStyle(color: tagColor, fontWeight: FontWeight.w800, fontSize: 11)),
        ),
      ],
    );
  }
}

class _PulsingSosButton extends StatefulWidget {
  final VoidCallback onTap;
  const _PulsingSosButton({required this.onTap});

  @override
  State<_PulsingSosButton> createState() => _PulsingSosButtonState();
}

class _PulsingSosButtonState extends State<_PulsingSosButton> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(seconds: 2), vsync: this)..repeat(reverse: true);
    _animation = Tween<double>(begin: 1.0, end: 1.05).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: ScaleTransition(
        scale: _animation,
        child: Container(
          width: double.infinity,
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [AppColors.emergencyRed, Color(0xFFDC2626)]),
            borderRadius: BorderRadius.circular(100),
            boxShadow: [BoxShadow(color: AppColors.emergencyRed.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.warning_rounded, color: Colors.white, size: 24),
                  SizedBox(width: 12),
                  Text('EMERGENCY SOS', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                ],
              ),
              Positioned(
                right: 0,
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
                  child: const Icon(Icons.chevron_right, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AqiCard extends StatelessWidget {
  final AqiService aqi;
  final VoidCallback onRefresh;
  final VoidCallback onTapAlert;
  const _AqiCard({required this.aqi, required this.onRefresh, required this.onTapAlert});

  @override
  Widget build(BuildContext context) {
    final data = aqi.currentAqi;
    final bgColor = data == null ? Colors.white : data.color == const Color(0xFFFFFF00) ? Colors.amber.shade600 : data.color;
    final textColor = data == null ? AppColors.darkText : Colors.white;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: bgColor.withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: aqi.isLoading
          ? const SizedBox(height: 52, child: Center(child: CircularProgressIndicator(color: Colors.white)))
          : data == null ? const Text('Could not fetch AQI') : _dataState(context, data),
    );
  }

  Widget _dataState(BuildContext context, AqiData data) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withValues(alpha: 0.3))),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('${data.aqi}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20)),
                  const Text('AQI', style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [const Icon(Icons.location_on, size: 14, color: Colors.white), const SizedBox(width: 4), Expanded(child: Text(data.locationName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14), overflow: TextOverflow.ellipsis))]),
                  const SizedBox(height: 4),
                  Text(data.category, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
                ],
              ),
            ),
            IconButton(onPressed: onRefresh, icon: const Icon(Icons.refresh, color: Colors.white, size: 20)),
          ],
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withValues(alpha: 0.05))),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.darkText)),
        ],
      ),
    );
  }
}
