import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:sms_sender_background/sms_sender.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:vibration/vibration.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../utils/app_theme.dart';
import '../../services/emergency_call_service.dart';

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});
  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  bool _sendLocation = true, _autoCall = true, _alertSeverity = true, _alertPeakFlow = true;

  void _triggerSOS() {
    final appState = context.read<AppState>();
    
    // Find the primary contact, or the first available contact
    final contacts = appState.emergencyContacts;
    if (contacts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('No emergency contacts found!'), backgroundColor: AppColors.emergencyRed));
      return;
    }
    
    final primaryContact = contacts.firstWhere(
      (c) => c.isPrimary,
      orElse: () => contacts.first,
    );

    // Start Alarm Sound and Vibration
    FlutterRingtonePlayer().playAlarm(looping: true, volume: 1.0, asAlarm: true);
    Vibration.vibrate(pattern: [500, 500, 500, 500], repeat: 0);

    showDialog(context: context, barrierDismissible: false, builder: (ctx) {
      int seconds = 3;
      bool cancelled = false;

      return StatefulBuilder(builder: (ctx, setD) {
        Future.delayed(const Duration(seconds: 1), () async {
          if (cancelled) return;
          if (seconds > 1) { 
            setD(() => seconds--); 
          } else { 
            FlutterRingtonePlayer().stop();
            Vibration.cancel();
            Navigator.pop(ctx); 
            _executeEmergency(); 
          }
        });
        
        return AlertDialog(
          backgroundColor: AppColors.darkCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.emergencyRed, size: 60),
            const SizedBox(height: 16),
            const Text('🆘 SOS ALARM ACTIVE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 22)),
            const SizedBox(height: 8),
            const Text('Sending alert and calling primary contact...', style: TextStyle(color: Colors.white70, fontSize: 14), textAlign: TextAlign.center),
            const SizedBox(height: 20),
            Text('$seconds', style: const TextStyle(color: AppColors.emergencyRed, fontSize: 72, fontWeight: FontWeight.w900)),
            const SizedBox(height: 20),
            SizedBox(width: double.infinity, height: 50, child: ElevatedButton(
              onPressed: () {
                cancelled = true;
                FlutterRingtonePlayer().stop();
                Vibration.cancel();
                Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.grey.shade700, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Text("CANCEL - I'm OK", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            )),
          ]),
        );
      });
    });
  }

  Future<void> _executeEmergency() async {
    final appState = context.read<AppState>();
    final contacts = appState.emergencyContacts;
    final primaryContact = contacts.firstWhere(
      (c) => c.isPrimary,
      orElse: () => contacts.isNotEmpty ? contacts.first : EmergencyContact(userId: 0, name: '911', relationship: 'Emergency', phone: '911'),
    );
    
    appState.addEmergencyEvent(EmergencyEvent(
      userId: appState.currentUser!.id!, date: DateTime.now().toIso8601String(),
      triggerType: 'Manual SOS', severity: 10, actionTaken: 'SOS Triggered - Calling ${primaryContact.name}',
      contactsNotified: appState.emergencyContacts.map((c) => c.name).join(', '),
    ));
    
    // Send automated SMS with Location and Explainability before calling
    if (await Permission.sms.request().isGranted) {
      String locationText = 'Location unavailable';
      if (_sendLocation) {
        try {
          bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
          LocationPermission perm = await Geolocator.checkPermission();
          if (perm == LocationPermission.denied) {
            perm = await Geolocator.requestPermission();
          }
          if (serviceEnabled && (perm == LocationPermission.whileInUse || perm == LocationPermission.always)) {
            Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
            locationText = 'https://www.google.com/maps/search/?api=1&query=${position.latitude},${position.longitude}';
          }
        } catch (e) {
          debugPrint('Location error: $e');
        }
      }

      // Latest history logic
      String historyText = 'No recent history.';
      if (appState.emergencyHistory.isNotEmpty) {
        historyText = 'Recent alerts: ' + appState.emergencyHistory.take(2).map((e) => e.triggerType).join(', ');
      }

      String message = "🚨 EMERGENCY SOS 🚨\n\nAsthma Emergency - I need immediate assistance.\n"
          "📍 Location: $locationText\n"
          "ℹ️ Reason: Manual SOS\n"
          "🕒 Time: ${DateTime.now().toString().split('.')[0]}\n"
          "📖 History: $historyText";

      await SmsSender().sendSms(phoneNumber: primaryContact.phone, message: message);
    }

    final success = await EmergencyCallService.instance.makeDirectCall(primaryContact.phone);
    if (!success) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Call failed: Please ensure Call Permission is granted.'), backgroundColor: AppColors.emergencyRed));
        _call(primaryContact.phone); 
      }
    }
  }

  void _call(String number) async {
    final uri = Uri.parse('tel:$number');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 16),
          Center(child: Text('Emergency', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800))),
          const SizedBox(height: 16),
          // Warning Banner
          Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.darkCard, borderRadius: BorderRadius.circular(16)),
            child: const Row(children: [
              Icon(Icons.warning, color: AppColors.warningYellow, size: 24),
              SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('⚠️ IF YOU ARE HAVING SEVERE SYMPTOMS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                Text('USE SOS IMMEDIATELY', style: TextStyle(color: Colors.white70, fontSize: 12)),
              ])),
            ]),
          ),
          const SizedBox(height: 24),
          // SOS Button
          Center(child: GestureDetector(
            onTap: _triggerSOS,
            child: Container(
              width: 180, height: 180,
              decoration: BoxDecoration(shape: BoxShape.circle,
                gradient: const RadialGradient(colors: [Color(0xFFFF4444), Color(0xFFCC0000)]),
                boxShadow: [BoxShadow(color: AppColors.emergencyRed.withValues(alpha: 0.4), blurRadius: 30, spreadRadius: 5)],
              ),
              child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.sos, color: Colors.white, size: 48),
                Text('SOS', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
                Text('3-SEC AUTO CALL', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
              ]),
            ),
          )),
          const SizedBox(height: 24),
          // Call 911
          SizedBox(width: double.infinity, height: 56, child: ElevatedButton.icon(
            onPressed: () => _call('911'),
            icon: const Icon(Icons.phone, size: 24),
            label: const Text('CALL 911', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          )),
          const SizedBox(height: 24),
          // Emergency Contacts
          Text('My Emergency Contacts', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          ...appState.emergencyContacts.map((c) => Container(
            margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              Container(width: 44, height: 44, decoration: BoxDecoration(color: c.isPrimary ? AppColors.lightBlue : AppColors.paleGreen, borderRadius: BorderRadius.circular(12)),
                child: Icon(c.relationship == 'Doctor' ? Icons.medical_services : Icons.person, color: c.isPrimary ? AppColors.primaryBlue : AppColors.primaryGreen)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (c.isPrimary) Container(margin: const EdgeInsets.only(left: 8), padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(6)),
                    child: const Text('PRIMARY', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.primaryBlue))),
                ]),
                Text('${c.relationship} • ${c.phone}', style: Theme.of(context).textTheme.bodySmall),
              ])),
              Container(width: 40, height: 40, decoration: BoxDecoration(color: AppColors.primaryGreen, borderRadius: BorderRadius.circular(10)),
                child: IconButton(icon: const Icon(Icons.phone, color: Colors.white, size: 20), onPressed: () => EmergencyCallService.instance.makeDirectCall(c.phone))),
            ]),
          )),
          const SizedBox(height: 24),
          // Auto-Alert Settings
          Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Auto-Alert Settings', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Send my location'), value: _sendLocation, activeColor: AppColors.primaryGreen, onChanged: (v) => setState(() => _sendLocation = v)),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Auto-call primary contact'), value: _autoCall, activeColor: AppColors.primaryGreen, onChanged: (v) => setState(() => _autoCall = v)),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Alert when severity ≥ 8'), value: _alertSeverity, activeColor: AppColors.primaryGreen, onChanged: (v) => setState(() => _alertSeverity = v)),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Alert when peak flow < 200'), value: _alertPeakFlow, activeColor: AppColors.primaryGreen, onChanged: (v) => setState(() => _alertPeakFlow = v)),
            ])),
          const SizedBox(height: 24),
          // Alert History
          Text('Alert History', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          if (appState.emergencyHistory.isEmpty)
            Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Center(child: Text('No emergency alerts yet', style: Theme.of(context).textTheme.bodyMedium)))
          else
            ...appState.emergencyHistory.take(5).map((e) => Container(
              margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                const Icon(Icons.history, color: AppColors.emergencyRed),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.triggerType, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(e.date, style: Theme.of(context).textTheme.bodySmall),
                ])),
              ]),
            )),
          const SizedBox(height: 32),
        ]),
      )),
    );
  }
}

