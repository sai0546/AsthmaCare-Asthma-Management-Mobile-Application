import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../utils/app_theme.dart';
import '../../services/aqi_service.dart';
import 'dart:async';
import '../../services/emergency_call_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sms_sender_background/sms_sender.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:vibration/vibration.dart';

/// Full-screen emergency overlay triggered automatically when AQI > 150.
class AqiEmergencyScreen extends StatefulWidget {
  const AqiEmergencyScreen({super.key});

  @override
  State<AqiEmergencyScreen> createState() => _AqiEmergencyScreenState();
}

class _AqiEmergencyScreenState extends State<AqiEmergencyScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _fadeController;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;

  Timer? _countdownTimer;
  int _countdown = 3;
  bool _callInitiated = false;

  @override
  void initState() {
    super.initState();
    _requestPermissions();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();

    _scaleAnim = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);

    // Start auto-call countdown
    _startCountdown();
    
    // Start Alarm Sound and Vibration
    FlutterRingtonePlayer().playAlarm(looping: true, volume: 1.0, asAlarm: true);
    Vibration.vibrate(pattern: [500, 500, 500, 500], repeat: 0);
  }

  Future<void> _requestPermissions() async {
    await Permission.phone.request();
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdown > 1) {
        setState(() => _countdown--);
      } else {
        timer.cancel();
        FlutterRingtonePlayer().stop();
        Vibration.cancel();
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
      if (await Permission.sms.request().isGranted) {
        String locationText = 'Location unavailable';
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

        String historyText = 'No recent history.';
        if (appState.emergencyHistory.isNotEmpty) {
          historyText = 'Recent alerts: ' + appState.emergencyHistory.take(2).map((e) => e.triggerType).join(', ');
        }

        String message = "🚨 EMERGENCY SOS 🚨\n\nAsthma Emergency - I need immediate assistance.\n"
            "📍 Location: $locationText\n"
            "ℹ️ Reason: Hazardous Air Quality (AQI > 150)\n"
            "🕒 Time: ${DateTime.now().toString().split('.')[0]}\n"
            "📖 History: $historyText";

        await SmsSender().sendSms(phoneNumber: primary.first.phone, message: message);
      }

      await EmergencyCallService.instance.makeDirectCall(primary.first.phone);
    } else {
      await EmergencyCallService.instance.makeDirectCall('911');
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pulseController.dispose();
    _fadeController.dispose();
    FlutterRingtonePlayer().stop();
    Vibration.cancel();
    super.dispose();
  }

  void _callEmergency() async {
    final uri = Uri.parse('tel:911');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  void _callPrimaryContact(BuildContext context) async {
    final appState = context.read<AppState>();
    final primary = appState.emergencyContacts
        .where((c) => c.isPrimary)
        .toList();
    if (primary.isNotEmpty) {
      final uri = Uri.parse('tel:${primary.first.phone}');
      if (await canLaunchUrl(uri)) await launchUrl(uri);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No primary contact set. Please add one in Emergency settings.'),
          backgroundColor: Colors.orange,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final aqi = context.watch<AqiService>();
    final appState = context.watch<AppState>();
    final aqiData = aqi.currentAqi;
    final aqiValue = aqiData?.aqi ?? 0;
    final location = aqiData?.locationName ?? 'Your Location';
    final primaryContact = appState.emergencyContacts
        .where((c) => c.isPrimary)
        .toList();

    return FadeTransition(
      opacity: _fadeAnim,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            children: [
              // Animated red background glow
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (_, __) => Container(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment.topCenter,
                        radius: 1.5,
                        colors: [
                          const Color(0xFFCC0000).withOpacity(
                              0.3 + 0.15 * _pulseController.value),
                          Colors.black,
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Content
              SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  children: [
                    const SizedBox(height: 12),

                    // Warning header
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.25),
                        borderRadius: BorderRadius.circular(30),
                        border:
                            Border.all(color: Colors.red.shade400, width: 1),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.warning_amber_rounded,
                              color: Colors.amber, size: 18),
                          SizedBox(width: 8),
                          Text(
                            'HAZARDOUS AIR QUALITY ALERT',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Pulsing AQI circle
                    AnimatedBuilder(
                      animation: _scaleAnim,
                      builder: (_, child) => Transform.scale(
                        scale: _scaleAnim.value,
                        child: child,
                      ),
                      child: Container(
                        width: 180,
                        height: 180,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              (aqiData?.color ?? Colors.red).withOpacity(0.9),
                              (aqiData?.color ?? Colors.red).withOpacity(0.4),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: (aqiData?.color ?? Colors.red)
                                  .withOpacity(0.5),
                              blurRadius: 40,
                              spreadRadius: 10,
                            )
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'AQI',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 2),
                            ),
                            Text(
                              '$aqiValue',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 54,
                                fontWeight: FontWeight.w900,
                                height: 1,
                              ),
                            ),
                            Text(
                              aqiData?.category ?? '',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Location
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.location_on,
                            color: Colors.redAccent, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          location,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 14),
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // Warning message
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.07),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: Colors.white.withOpacity(0.12)),
                      ),
                      child: const Column(
                        children: [
                          Text(
                            '⚠️ DANGER FOR ASTHMA PATIENTS',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Current air quality is extremely dangerous for people with respiratory conditions. '
                            'Stay indoors, use your rescue inhaler, and seek immediate medical assistance if you experience any symptoms.',
                            style: TextStyle(
                                color: Colors.white70, fontSize: 13, height: 1.5),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    // CALL 112 Emergency Button
                    if (!_callInitiated)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        alignment: Alignment.center,
                        child: Text(
                          primaryContact.isNotEmpty
                              ? 'Calling ${primaryContact.first.name} in $_countdown...'
                              : 'Auto-calling 911 in $_countdown...',
                          style: const TextStyle(
                            color: Colors.amber,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),

                    SizedBox(
                      width: double.infinity,
                      child: AnimatedBuilder(
                        animation: _pulseController,
                        builder: (_, child) => Transform.scale(
                          scale: 1.0 + 0.03 * _pulseController.value,
                          child: child,
                        ),
                        child: ElevatedButton.icon(
                          onPressed: () {
                            _countdownTimer?.cancel();
                            _callEmergency();
                          },
                          icon: const Icon(Icons.phone, size: 26, color: Colors.white),
                          label: Text(
                            primaryContact.isNotEmpty
                                ? 'CALL ${primaryContact.first.name.toUpperCase()}'
                                : 'CALL 911 – EMERGENCY',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 1,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.emergencyRed,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                            elevation: 8,
                            shadowColor:
                                AppColors.emergencyRed.withOpacity(0.5),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Call Primary Contact button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _callPrimaryContact(context),
                        icon: const Icon(Icons.person, color: Colors.white70),
                        label: Text(
                          primaryContact.isNotEmpty
                              ? 'CALL ${primaryContact.first.name.toUpperCase()}'
                              : 'CALL PRIMARY CONTACT',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: const BorderSide(color: Colors.white30, width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Dismiss button
                    TextButton(
                      onPressed: () {
                        _countdownTimer?.cancel();
                        Navigator.of(context).pop();
                      },
                      child: const Text(
                        'I\'m Indoors — Cancel Call & Dismiss',
                        style: TextStyle(color: Colors.white54, fontSize: 14),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Safety tips
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '🛡️ Immediate Safety Steps:',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13),
                          ),
                          SizedBox(height: 8),
                          _TipRow(
                              icon: '🏠',
                              text: 'Stay indoors with windows closed'),
                          _TipRow(
                              icon: '💊',
                              text: 'Use your rescue inhaler immediately'),
                          _TipRow(
                              icon: '😷',
                              text: 'Wear N95 mask if outdoors is necessary'),
                          _TipRow(
                              icon: '🌬️',
                              text: 'Use air purifier if available'),
                          _TipRow(
                              icon: '📵',
                              text: 'Avoid strenuous activity'),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipRow extends StatelessWidget {
  final String icon;
  final String text;
  const _TipRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 15)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style:
                    const TextStyle(color: Colors.white70, fontSize: 12.5)),
          ),
        ],
      ),
    );
  }
}
