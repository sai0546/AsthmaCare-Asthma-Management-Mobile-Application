import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/app_state.dart';
import '../../utils/app_theme.dart';
import '../../services/pdf_report_service.dart';
import 'package:go_router/go_router.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int _selectedRange = 0; // 0=7D, 1=30D, 2=90D
  bool _isGeneratingPdf = false;

  Future<void> _generatePdfReport() async {
    final appState = context.read<AppState>();
    if (appState.currentUser == null) return;

    setState(() => _isGeneratingPdf = true);

    try {
      await PdfReportService.generateAndDownloadReport(
        user: appState.currentUser!,
        symptoms: appState.symptoms,
        peakFlows: appState.peakFlows,
        medications: appState.medications,
        foodLogs: appState.foodLogs,
        voiceAssessments: appState.voiceAssessments,
        emergencyHistory: appState.emergencyHistory,
        appointments: appState.appointments,
        emergencyContacts: appState.emergencyContacts,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Report generated successfully!'),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error generating report: $e'),
          backgroundColor: AppColors.emergencyRed,
        ),
      );
    }

    setState(() => _isGeneratingPdf = false);
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final symptoms = appState.symptoms;
    final peakFlows = appState.peakFlows;
    final daysLogged = symptoms.length;
    final avgPeak = peakFlows.isEmpty ? 0 : (peakFlows.map((p) => p.reading).reduce((a, b) => a + b) / peakFlows.length).round();

    // Count triggers
    int coughDays = symptoms.where((s) => s.cough).length;
    int wheezeDays = symptoms.where((s) => s.wheezing).length;
    int shortDays = symptoms.where((s) => s.shortnessBreath).length;
    int tightDays = symptoms.where((s) => s.chestTightness).length;

    // Count trigger types
    int trigExercise = symptoms.where((s) => s.triggerExercise).length;
    int trigCold = symptoms.where((s) => s.triggerCold).length;
    int trigPollen = symptoms.where((s) => s.triggerPollen).length;
    int trigStress = symptoms.where((s) => s.triggerStress).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.darkText, size: 20),
          onPressed: () => GoRouter.of(context).go('/home'),
        ),
        title: const Text('Health Reports', style: TextStyle(color: AppColors.darkText, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
        centerTitle: true,
      ),
      body: SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 8),
          const SizedBox(height: 8),
          const SizedBox(height: 4),
          Text('Your health analytics overview', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 20),
          // Date Range
          Row(children: [
            _RangeChip('7 Days', _selectedRange == 0, () => setState(() => _selectedRange = 0)),
            const SizedBox(width: 8),
            _RangeChip('30 Days', _selectedRange == 1, () => setState(() => _selectedRange = 1)),
            const SizedBox(width: 8),
            _RangeChip('90 Days', _selectedRange == 2, () => setState(() => _selectedRange = 2)),
          ]),
          const SizedBox(height: 20),
          // Quick Stats
          Row(children: [
            Expanded(child: _StatCard('$daysLogged', 'Days Logged', Icons.calendar_today, AppColors.primaryGreen)),
            const SizedBox(width: 10),
            Expanded(child: _StatCard('85%', 'Adherence', Icons.medical_services, AppColors.primaryBlue)),
            const SizedBox(width: 10),
            Expanded(child: _StatCard('$avgPeak', 'Avg Peak', Icons.air, AppColors.primaryPurple)),
          ]),
          const SizedBox(height: 24),
          // Symptom Frequency
          Text('Symptom Frequency', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              _FreqBar('Cough', coughDays, daysLogged > 0 ? daysLogged : 1, AppColors.primaryGreen),
              const SizedBox(height: 10),
              _FreqBar('Wheeze', wheezeDays, daysLogged > 0 ? daysLogged : 1, AppColors.primaryBlue),
              const SizedBox(height: 10),
              _FreqBar('Shortness', shortDays, daysLogged > 0 ? daysLogged : 1, AppColors.warningYellow),
              const SizedBox(height: 10),
              _FreqBar('Tightness', tightDays, daysLogged > 0 ? daysLogged : 1, AppColors.emergencyRed),
            ])),
          const SizedBox(height: 24),
          // Peak Flow Trend
          Text('Peak Flow Trend', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Container(height: 200, padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: peakFlows.isEmpty
              ? Center(child: Text('No data yet', style: Theme.of(context).textTheme.bodyMedium))
              : LineChart(LineChartData(
                  gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: 50, getDrawingHorizontalLine: (v) => FlLine(color: Colors.grey.shade200, strokeWidth: 1)),
                  borderData: FlBorderData(show: false),
                  titlesData: const FlTitlesData(leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)), topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)), rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)), bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false))),
                  lineBarsData: [LineChartBarData(
                    spots: peakFlows.take(14).toList().reversed.toList().asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.reading.toDouble())).toList(),
                    isCurved: true, color: AppColors.primaryGreen, barWidth: 3,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(show: true, color: AppColors.primaryGreen.withValues(alpha: 0.1)),
                  )],
                ))),
          const SizedBox(height: 24),
          // Top Triggers
          Text('Top Triggers', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              _TriggerRow('Exercise', trigExercise, Icons.directions_run),
              _TriggerRow('Cold Air', trigCold, Icons.ac_unit),
              _TriggerRow('Pollen', trigPollen, Icons.grass),
              _TriggerRow('Stress', trigStress, Icons.psychology),
            ])),
          const SizedBox(height: 24),
          // Download / Export
          Text('Download Report', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('Download your complete medical report as PDF', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 12),
          // PDF Download Button (prominent)
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: _isGeneratingPdf ? null : _generatePdfReport,
              icon: _isGeneratingPdf
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.picture_as_pdf, size: 24),
              label: Text(
                _isGeneratingPdf ? 'Generating Report...' : 'DOWNLOAD FULL REPORT (PDF)',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.emergencyRed,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // What's included info
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.paleGreen,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('📋 Report Includes:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(height: 8),
              _reportItem('Patient Information & Emergency Contacts'),
              _reportItem('Asthma Action Plan (Green/Yellow/Red Zones)'),
              _reportItem('Current Medications & Dosages'),
              _reportItem('Symptom Tracking Summary & Trigger Analysis'),
              _reportItem('Peak Flow Readings & Trends'),
              _reportItem('Upcoming Appointments'),
              _reportItem('Emergency Alert History'),
              _reportItem('Medical Disclaimer'),
            ]),
          ),
          const SizedBox(height: 16),
          // Quick export buttons
          Row(children: [
            Expanded(child: OutlinedButton.icon(
              onPressed: _isGeneratingPdf ? null : _generatePdfReport,
              icon: const Icon(Icons.picture_as_pdf, size: 18), label: const Text('PDF'),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.emergencyRed, side: const BorderSide(color: AppColors.emergencyRed), padding: const EdgeInsets.symmetric(vertical: 14)),
            )),
            const SizedBox(width: 12),
            Expanded(child: OutlinedButton.icon(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Excel export coming soon'))),
              icon: const Icon(Icons.table_chart, size: 18), label: const Text('Excel'),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.primaryGreen, side: const BorderSide(color: AppColors.primaryGreen), padding: const EdgeInsets.symmetric(vertical: 14)),
            )),
            const SizedBox(width: 12),
            Expanded(child: OutlinedButton.icon(
              onPressed: _isGeneratingPdf ? null : () async {
                final appState = context.read<AppState>();
                if (appState.currentUser == null) return;
                setState(() => _isGeneratingPdf = true);
                try {
                  await PdfReportService.generateAndShareReport(
                    user: appState.currentUser!, symptoms: appState.symptoms, peakFlows: appState.peakFlows,
                    medications: appState.medications, foodLogs: appState.foodLogs,
                    voiceAssessments: appState.voiceAssessments, emergencyHistory: appState.emergencyHistory,
                    appointments: appState.appointments, emergencyContacts: appState.emergencyContacts,
                  );
                } catch (e) {
                   if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error sharing: $e'), backgroundColor: AppColors.emergencyRed));
                }
                if (mounted) setState(() => _isGeneratingPdf = false);
              },
              icon: const Icon(Icons.share, size: 18), label: const Text('Share'),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.primaryBlue, side: const BorderSide(color: AppColors.primaryBlue), padding: const EdgeInsets.symmetric(vertical: 14)),
            )),
          ]),
          const SizedBox(height: 32),
        ]),
      )),
    );
  }

  Widget _reportItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(children: [
        const Icon(Icons.check_circle, color: AppColors.primaryGreen, size: 16),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 12, color: AppColors.darkText))),
      ]),
    );
  }
}

class _RangeChip extends StatelessWidget {
  final String label; final bool selected; final VoidCallback onTap;
  const _RangeChip(this.label, this.selected, this.onTap);
  @override
  Widget build(BuildContext context) {
    return GestureDetector(onTap: onTap, child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(color: selected ? AppColors.primaryGreen : Colors.white, borderRadius: BorderRadius.circular(24)),
      child: Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.secondaryText)),
    ));
  }
}

class _StatCard extends StatelessWidget {
  final String value, label; final IconData icon; final Color color;
  const _StatCard(this.value, this.label, this.icon, this.color);
  @override
  Widget build(BuildContext context) {
    return Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 32, height: 32, decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: color, size: 18)),
        const SizedBox(height: 12),
        Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.darkText)),
        Text(label, style: TextStyle(fontSize: 11, color: AppColors.secondaryText)),
      ]));
  }
}

class _FreqBar extends StatelessWidget {
  final String label; final int count, max; final Color color;
  const _FreqBar(this.label, this.count, this.max, this.color);
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      SizedBox(width: 70, child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
      Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(value: count / max, minHeight: 10, backgroundColor: Colors.grey.shade200, valueColor: AlwaysStoppedAnimation(color)))),
      const SizedBox(width: 8),
      Text('$count', style: TextStyle(fontWeight: FontWeight.w700, color: color)),
    ]);
  }
}

class _TriggerRow extends StatelessWidget {
  final String label; final int count; final IconData icon;
  const _TriggerRow(this.label, this.count, this.icon);
  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Icon(icon, size: 20, color: AppColors.secondaryText),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500))),
        Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), decoration: BoxDecoration(color: AppColors.paleGreen, borderRadius: BorderRadius.circular(8)),
          child: Text('$count', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primaryGreen))),
      ]));
  }
}
