import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../providers/app_state.dart';
import '../../utils/app_theme.dart';
import '../../services/pdf_report_service.dart';

class AnalyticsDashboardScreen extends StatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  State<AnalyticsDashboardScreen> createState() => _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen> {
  bool _isGeneratingPdf = false;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.darkText, size: 20),
          onPressed: () => GoRouter.of(context).go('/home'),
        ),
        title: const Text('Clinical Insights', style: TextStyle(color: AppColors.darkText, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              _buildMetricSummary(appState),
              const SizedBox(height: 32),
              
              const Text('Peak Flow Volatility', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              _buildChartBox('Morning vs Evening Performance', _buildPeakFlowTrend(appState)),
              
              const SizedBox(height: 32),
              const Text('Trigger Distribution', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              _buildChartBox('Symptom Frequency Analysis', _buildTriggerPieChart(appState)),
              
              const SizedBox(height: 32),
              const Text('Respiratory Stability', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              _buildChartBox('Voice Assessment Scores', _buildStabilityBarChart(appState)),
              
              const SizedBox(height: 48),
              _buildReportActions(appState),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricSummary(AppState state) {
    return Row(
      children: [
        _MetricCard('Avg Peak Flow', '${state.peakFlows.isEmpty ? 0 : (state.peakFlows.map((p) => p.reading).reduce((a, b) => a + b) / state.peakFlows.length).round()} L/m', AppColors.primaryGreen),
        const SizedBox(width: 12),
        _MetricCard('SOS Events', '${state.emergencyHistory.length}', AppColors.emergencyRed),
        const SizedBox(width: 12),
        _MetricCard('Adherence', '88%', AppColors.primaryBlue),
      ],
    );
  }

  Widget _buildChartBox(String title, Widget chart) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.w700, fontSize: 13, letterSpacing: 0.5)),
          const SizedBox(height: 24),
          SizedBox(height: 220, child: chart),
        ],
      ),
    );
  }

  Widget _buildPeakFlowTrend(AppState state) {
    if (state.peakFlows.isEmpty) return const Center(child: Text('Insufficient historical data'));
    
    final spots = state.peakFlows.take(7).toList().asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.reading.toDouble());
    }).toList();

    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.primaryGreen,
            barWidth: 4,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.primaryGreen.withOpacity(0.1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTriggerPieChart(AppState state) {
    if (state.symptoms.isEmpty) return const Center(child: Text('Gathering trigger data...'));
    
    final coughCount = state.symptoms.where((s) => s.cough).length.toDouble() + 1;
    final wheezeCount = state.symptoms.where((s) => s.wheezing).length.toDouble() + 1;
    final shortness = state.symptoms.where((s) => s.severity >= 5).length.toDouble() + 1;

    return PieChart(
      PieChartData(
        sectionsSpace: 4,
        centerSpaceRadius: 40,
        sections: [
          PieChartSectionData(color: AppColors.primaryGreen, value: coughCount, title: 'Cough', radius: 50, titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
          PieChartSectionData(color: AppColors.primaryBlue, value: wheezeCount, title: 'Wheeze', radius: 50, titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
          PieChartSectionData(color: AppColors.warningYellow, value: shortness, title: 'Severe', radius: 50, titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
        ],
      ),
    );
  }

  Widget _buildStabilityBarChart(AppState state) {
    if (state.voiceAssessments.isEmpty) return const Center(child: Text('No assessments yet'));
    
    return BarChart(
      BarChartData(
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        barGroups: state.voiceAssessments.take(5).toList().asMap().entries.map((e) {
          return BarChartGroupData(
            x: e.key,
            barRods: [
              BarChartRodData(
                toY: (10 - e.value.severityScore).toDouble(),
                color: AppColors.primaryBlue,
                width: 16,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildReportActions(AppState appState) {
     return Container(
       padding: const EdgeInsets.all(24),
       decoration: BoxDecoration(
         color: AppColors.darkText,
         borderRadius: BorderRadius.circular(24),
       ),
       child: Column(
         children: [
           const Text('AWAITING REVIEW?', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
           const SizedBox(height: 8),
           const Text('Generate your encrypted health archive to share with your clinician.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 13)),
           const SizedBox(height: 24),
           Row(
             children: [
               Expanded(
                 child: _ActionButton(
                   'DOWNLOAD', 
                   Icons.download_rounded, 
                   _isGeneratingPdf ? null : () async {
                     setState(() => _isGeneratingPdf = true);
                     try {
                       await PdfReportService.generateAndDownloadReport(
                        user: appState.currentUser!, symptoms: appState.symptoms, peakFlows: appState.peakFlows,
                        medications: appState.medications, foodLogs: appState.foodLogs,
                        voiceAssessments: appState.voiceAssessments, emergencyHistory: appState.emergencyHistory,
                        appointments: appState.appointments, emergencyContacts: appState.emergencyContacts,
                       );
                     } catch (e) {
                       if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                     }
                     if (mounted) setState(() => _isGeneratingPdf = false);
                   }
                 ),
               ),
               const SizedBox(width: 12),
               Expanded(
                 child: _ActionButton(
                   'SHARE PDF', 
                   Icons.share_rounded, 
                   _isGeneratingPdf ? null : () async {
                      setState(() => _isGeneratingPdf = true);
                      try {
                        await PdfReportService.generateAndShareReport(
                          user: appState.currentUser!, symptoms: appState.symptoms, peakFlows: appState.peakFlows,
                          medications: appState.medications, foodLogs: appState.foodLogs,
                          voiceAssessments: appState.voiceAssessments, emergencyHistory: appState.emergencyHistory,
                          appointments: appState.appointments, emergencyContacts: appState.emergencyContacts,
                        );
                      } catch (e) {
                        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                      }
                      if (mounted) setState(() => _isGeneratingPdf = false);
                   }
                 ),
               ),
             ],
           ),
         ],
       ),
     );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String val;
  final Color col;
  const _MetricCard(this.label, this.val, this.col);
  @override
  Widget build(BuildContext context) {
    return Expanded(child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(val, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: col)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.tertiaryText)),
      ]),
    ));
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  const _ActionButton(this.label, this.icon, this.onTap);
  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1)),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.darkText,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 0,
      ),
    );
  }
}
