import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';
import '../../providers/app_state.dart';
import '../../services/pdf_report_service.dart';
import '../../utils/app_theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _fingerprintEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadFingerprint();
  }

  Future<void> _loadFingerprint() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _fingerprintEnabled = prefs.getBool('fingerprintEnabled') ?? false);
  }

  Future<void> _toggleFingerprint(bool val) async {
    if (val) {
      final appState = context.read<AppState>();
      final user = appState.currentUser;
      if (user == null || appState.isGoogleUser) {
        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Available for email accounts only.'), backgroundColor: AppColors.warningYellow));
        }
        return;
      }

      final LocalAuthentication localAuth = LocalAuthentication();
      try {
        final authenticated = await localAuth.authenticate(
          localizedReason: 'Verify your biometric to enable secure login',
          options: const AuthenticationOptions(stickyAuth: true, biometricOnly: true),
        );
        
        if (!authenticated) {
            if (mounted) {
               ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Verification failed. Try Again.'), backgroundColor: AppColors.emergencyRed));
            }
            return;
        }

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('fingerprintEnabled', true);
        await prefs.setString('fingerprintEmail', user.email);
        await prefs.setString('fingerprintPass', user.password);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Biometrics enabled!'), backgroundColor: AppColors.primaryGreen));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Biometric Setup Error: $e'), backgroundColor: AppColors.emergencyRed));
        return;
      }
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('fingerprintEnabled', false);
      await prefs.remove('fingerprintEmail');
      await prefs.remove('fingerprintPass');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Biometrics disabled'), backgroundColor: AppColors.secondaryText));
    }
    setState(() => _fingerprintEnabled = val);
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final user = appState.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.darkText, size: 20), onPressed: () => GoRouter.of(context).go('/home')),
        title: const Text('My Health Passport', style: TextStyle(color: AppColors.darkText, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(bottomLeft: Radius.circular(32), bottomRight: Radius.circular(32)),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 45,
                    backgroundColor: AppColors.primaryGreen.withValues(alpha: 0.1),
                    child: Text(user?.name.substring(0, 1).toUpperCase() ?? 'U', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.primaryGreen)),
                  ),
                  const SizedBox(height: 16),
                  Text(user?.name ?? 'Loading...', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                  Text(user?.email ?? '', style: TextStyle(color: Colors.grey.shade500, fontSize: 13, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _StatChip(Icons.cake, '${user?.age ?? "--"} yrs'),
                      const SizedBox(width: 12),
                      _StatChip(Icons.history_edu, 'Since ${user?.diagnosisYear ?? "--"}'),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            // Connectivity Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(child: _ActionSquare(Icons.emergency_share, 'Emergency\nSOS', AppColors.emergencyRed, () => GoRouter.of(context).go('/emergency'))),
                  const SizedBox(width: 12),
                  Expanded(child: _ActionSquare(Icons.people_alt, 'Emergency\nContacts', AppColors.primaryBlue, () => GoRouter.of(context).push('/emergency-contact-setup'))),
                  const SizedBox(width: 12),
                  Expanded(child: _ActionSquare(Icons.folder_shared, 'Medical\nVault', AppColors.warningYellow, () => GoRouter.of(context).go('/vault'))),
                ],
              ),
            ),

            const SizedBox(height: 32),
            // Edge-to-Edge Action Plan
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
              decoration: BoxDecoration(
                color: AppColors.darkText,
                image: DecorationImage(image: const NetworkImage('https://images.unsplash.com/photo-1542831371-29b0f74f9713?q=80&w=2070&auto=format&fit=crop'), fit: BoxFit.cover, opacity: 0.1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('ASTHMA ACTION PLAN', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                  const SizedBox(height: 8),
                  Text('Clinical thresholds for emergency management', style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 13)),
                  const SizedBox(height: 28),
                  _ActionPlanZone(
                    title: 'GREEN ZONE: CONTROL',
                    range: '80-100% Personal Best',
                    desc: 'Maintain daily medication. Breathing is good.',
                    color: AppColors.primaryGreen,
                  ),
                  const SizedBox(height: 16),
                  _ActionPlanZone(
                    title: 'YELLOW ZONE: CAUTION',
                    range: '50-80% Personal Best',
                    desc: 'Symptoms present. Use rescue medications.',
                    color: AppColors.warningYellow,
                  ),
                  const SizedBox(height: 16),
                  _ActionPlanZone(
                    title: 'RED ZONE: EMERGENCY',
                    range: '< 50% Personal Best',
                    desc: 'Severe breathing issues. CALL SOS NOW.',
                    color: AppColors.emergencyRed,
                    isUrgent: true,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),
            // Settings Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('SECURITY & PREFERENCES', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 1, color: AppColors.secondaryText)),
                  const SizedBox(height: 16),
                  _SettingsTile(Icons.fingerprint, 'Biometric Login', _fingerprintEnabled, (v) => _toggleFingerprint(v)),
                  _SettingsTile(Icons.notifications_active, 'Critical Alerts', appState.notificationsEnabled, (v) => appState.toggleNotifications(v)),
                  const SizedBox(height: 24),
                  
                  // Logout
                  SizedBox(
                    width: double.infinity, height: 60,
                    child: OutlinedButton(
                      onPressed: () => _showLogout(appState),
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.emergencyRed), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                      child: const Text('LOGOUT ACCOUNT', style: TextStyle(color: AppColors.emergencyRed, fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ),

            // App Info Section
            const SizedBox(height: 48),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32),
              color: Colors.white,
              child: Column(
                children: [
                  const Text('ASTHMA CARE', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 2)),
                  const SizedBox(height: 8),
                  Text('Advanced Monitoring Systems • Version 2.5.7', style: TextStyle(color: Colors.grey.shade400, fontSize: 11, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 24),
                  Text(
                    'Developed by Sai Sandeep & Yaswanth Chowdary. Built for patients, by researchers. All data is encrypted locally on your physical device hardware.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12, height: 1.6),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _generatePdf(AppState appState) async {
    if (appState.currentUser == null) return;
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
  }

  void _showLogout(AppState appState) {
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Logout?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Stay')),
        TextButton(onPressed: () { appState.logout(); GoRouter.of(context).go('/login'); }, child: const Text('Logout', style: TextStyle(color: Colors.red))),
      ],
    ));
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon; final String label;
  const _StatChip(this.icon, this.label);
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(100)),
      child: Row(children: [Icon(icon, size: 14, color: AppColors.primaryGreen), const SizedBox(width: 6), Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))]),
    );
  }
}

class _ActionSquare extends StatelessWidget {
  final IconData icon; final String label; final Color color; final VoidCallback onTap;
  const _ActionSquare(this.icon, this.label, this.color, this.onTap);
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 100,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))]),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, height: 1.2)),
          ],
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon; final String label; final bool value; final Function(bool) onChanged;
  const _SettingsTile(this.icon, this.label, this.value, this.onChanged);
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryGreen, size: 24),
          const SizedBox(width: 16),
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
          Switch.adaptive(value: value, onChanged: onChanged, activeColor: AppColors.primaryGreen),
        ],
      ),
    );
  }
}

class _ActionPlanZone extends StatelessWidget {
  final String title, range, desc; final Color color; final bool isUrgent;
  const _ActionPlanZone({required this.title, required this.range, required this.desc, required this.color, this.isUrgent = false});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 8, height: 80, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10))),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 15)),
                Text(range, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 6),
                Text(desc, style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12)),
              ],
            ),
          ),
          if (isUrgent) const Icon(Icons.flash_on, color: AppColors.emergencyRed, size: 20),
        ],
      ),
    );
  }
}
