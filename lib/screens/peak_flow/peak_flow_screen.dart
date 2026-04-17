import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../utils/app_theme.dart';

class PeakFlowScreen extends StatefulWidget {
  const PeakFlowScreen({super.key});
  @override
  State<PeakFlowScreen> createState() => _PeakFlowScreenState();
}

class _PeakFlowScreenState extends State<PeakFlowScreen> {
  int _reading = 350;
  final _readingController = TextEditingController(text: '350');

  Color _zoneColor(String z) => z == 'Green' ? AppColors.primaryGreen : z == 'Yellow' ? AppColors.warningYellow : AppColors.emergencyRed;

  void _deletePeakFlow(int id) {
    context.read<AppState>().removePeakFlow(id);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reading removed'), backgroundColor: AppColors.secondaryText),
    );
  }

  Future<void> _save() async {
    final appState = context.read<AppState>();
    final zone = appState.getPeakFlowZone(_reading);
    await appState.addPeakFlow(PeakFlow(userId: appState.currentUser!.id!, date: DateTime.now().toIso8601String(), reading: _reading, zone: zone));
    if (!mounted) return;
    if (_reading < 200) {
      showDialog(context: context, barrierDismissible: false, builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.emergencyRed, size: 60),
          const SizedBox(height: 16),
          const Text('⚠️ RED ZONE ALERT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20)),
          const SizedBox(height: 8),
          Text('Peak flow $_reading L/min is critically low!', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, height: 48, child: ElevatedButton(
            onPressed: () { Navigator.pop(ctx); GoRouter.of(context).go('/emergency'); },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.emergencyRed),
            child: const Text('GO TO EMERGENCY'),
          )),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Dismiss', style: TextStyle(color: Colors.white54))),
        ]),
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved: $_reading L/min ($zone)'), backgroundColor: AppColors.primaryGreen));
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final zone = appState.getPeakFlowZone(_reading);
    final zc = _zoneColor(zone);
    final pb = appState.currentUser?.personalBestPeakFlow ?? 380;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: AppColors.darkText), onPressed: () => context.pop()),
        title: Text('Peak Flow', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(children: [
          const SizedBox(height: 16),
          // Gauge
          Stack(alignment: Alignment.center, children: [
            SizedBox(width: 200, height: 200, child: CircularProgressIndicator(value: _reading / (pb * 1.2), strokeWidth: 12, backgroundColor: Colors.grey.shade200, valueColor: AlwaysStoppedAnimation(zc), strokeCap: StrokeCap.round)),
            Column(children: [
              Text('TODAY', style: TextStyle(color: zc, fontWeight: FontWeight.w600, fontSize: 12)),
              Text('$_reading', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900)),
              const Text('L/min', style: TextStyle(color: AppColors.secondaryText)),
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), decoration: BoxDecoration(color: zc.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                child: Text('$zone Zone', style: TextStyle(color: zc, fontWeight: FontWeight.w600, fontSize: 12))),
            ]),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: ElevatedButton(onPressed: () {
              showDialog(context: context, builder: (ctx) => AlertDialog(
                title: const Text('Enter Reading'), content: TextField(controller: _readingController, keyboardType: TextInputType.number, decoration: const InputDecoration(suffixText: 'L/min')),
                actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), ElevatedButton(onPressed: () { final v = int.tryParse(_readingController.text); if (v != null && v > 0) setState(() => _reading = v); Navigator.pop(ctx); }, child: const Text('Set'))],
              ));
            }, child: const Text('Edit Reading'))),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton(onPressed: _save, child: const Text('Save'))),
          ]),
          const SizedBox(height: 24),
          // Zone Guide
          _buildZoneGuide(context),
          const SizedBox(height: 24),
          // Chart
          _buildChart(appState),
          const SizedBox(height: 24),
          // History
          _buildHistory(context, appState),
          const SizedBox(height: 32),
        ]),
      ),
    );
  }

  Widget _buildZoneGuide(BuildContext ctx) {
    return Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(children: [
        Align(alignment: Alignment.centerLeft, child: Text('Zone Guide', style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
        const SizedBox(height: 12),
        _zoneRow(AppColors.primaryGreen, '🟢 Green Zone', '320-380', 'All good'),
        const SizedBox(height: 8),
        _zoneRow(AppColors.warningYellow, '🟡 Yellow Zone', '240-319', 'Caution'),
        const SizedBox(height: 8),
        _zoneRow(AppColors.emergencyRed, '🔴 Red Zone', '< 240', 'Emergency'),
      ]));
  }

  Widget _zoneRow(Color c, String title, String range, String desc) {
    return Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: c.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: c)),
        const Spacer(),
        Text(range, style: TextStyle(fontWeight: FontWeight.w700, color: c)),
      ]));
  }

  Widget _buildChart(AppState appState) {
    if (appState.peakFlows.isEmpty) return const SizedBox();
    final data = appState.peakFlows.take(7).toList().reversed.toList();
    return Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(children: [
        Align(alignment: Alignment.centerLeft, child: Text('Last 7 Days', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
        const SizedBox(height: 16),
        SizedBox(height: 150, child: LineChart(LineChartData(
          gridData: const FlGridData(show: false), borderData: FlBorderData(show: false),
          titlesData: const FlTitlesData(leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)), topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)), rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)), bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false))),
          lineBarsData: [LineChartBarData(spots: data.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.reading.toDouble())).toList(), isCurved: true, color: AppColors.primaryGreen, barWidth: 3, dotData: const FlDotData(show: true), belowBarData: BarAreaData(show: true, color: AppColors.primaryGreen.withValues(alpha: 0.1)))],
        ))),
      ]));
  }

  Widget _buildHistory(BuildContext ctx, AppState appState) {
    if (appState.peakFlows.isEmpty) return const SizedBox();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Recent', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
      const SizedBox(height: 8),
      ...appState.peakFlows.take(5).map((p) => Dismissible(
        key: Key('pf_${p.id}'),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(color: AppColors.emergencyRed, borderRadius: BorderRadius.circular(14)),
          child: const Icon(Icons.delete, color: Colors.white),
        ),
        onDismissed: (_) {
          if (p.id != null) _deletePeakFlow(p.id!);
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Container(width: 36, height: 36, decoration: BoxDecoration(color: AppColors.paleGreen, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.calendar_today, color: AppColors.primaryGreen, size: 16)),
            const SizedBox(width: 12),
            Expanded(child: Text(DateFormat('EEE, MMM d').format(DateTime.tryParse(p.date) ?? DateTime.now()), style: const TextStyle(fontWeight: FontWeight.w600))),
            Text('${p.reading}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: _zoneColor(p.zone).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
              child: Text(p.zone, style: TextStyle(color: _zoneColor(p.zone), fontWeight: FontWeight.w600, fontSize: 12)),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () { if (p.id != null) _deletePeakFlow(p.id!); },
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: AppColors.lightRed, borderRadius: BorderRadius.circular(6)),
                child: const Icon(Icons.delete_outline, color: AppColors.emergencyRed, size: 18),
              ),
            ),
          ]),
        ),
      )),
      Center(child: Padding(
        padding: const EdgeInsets.only(top: 8.0),
        child: Text('← Swipe left to delete', style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
      )),
    ]);
  }
}
