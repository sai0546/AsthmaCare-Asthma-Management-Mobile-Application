import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:vibration/vibration.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sms_sender_background/sms_sender.dart';
import '../../services/emergency_call_service.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../utils/app_theme.dart';

class SymptomScreen extends StatefulWidget {
  const SymptomScreen({super.key});
  @override
  State<SymptomScreen> createState() => _SymptomScreenState();
}

class _SymptomScreenState extends State<SymptomScreen> {
  DateTime _selectedDate = DateTime.now();
  bool _cough = false, _wheeze = false, _shortness = false, _tightness = false;
  double _severity = 3;
  bool _trigPollen = false, _trigExercise = false, _trigCold = false;
  bool _trigStress = false, _trigFood = false, _trigSmoke = false;
  final _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    await Permission.notification.request();
  }

  void _deleteLog(int id) {
    context.read<AppState>().removeSymptom(id);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Symptom log removed'), backgroundColor: AppColors.secondaryText),
    );
  }

  Future<void> _save() async {
    final appState = context.read<AppState>();
    final symptom = Symptom(
      userId: appState.currentUser!.id!,
      date: DateFormat('yyyy-MM-dd').format(_selectedDate),
      cough: _cough, wheezing: _wheeze, shortnessBreath: _shortness, chestTightness: _tightness,
      severity: _severity.round(),
      triggerPollen: _trigPollen, triggerExercise: _trigExercise, triggerCold: _trigCold,
      triggerStress: _trigStress, triggerFood: _trigFood, triggerSmoke: _trigSmoke,
      notes: _notesController.text.isEmpty ? null : _notesController.text,
    );
    await appState.addSymptom(symptom);
    if (!mounted) return;

    // Check auto-emergency
    if (_severity >= 8) {
      _showEmergencyDialog();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Symptom entry saved!'), backgroundColor: AppColors.primaryGreen),
        );
        context.pop(); // Go back after saving non-severe
      }
    }
  }

  void _showEmergencyDialog() {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.9),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (ctx, anim1, anim2) => _EmergencyCountdownDialog(
        onCancel: () => Navigator.pop(ctx),
        onComplete: () {
          Navigator.pop(ctx);
          // Stay on a "Status: Emergency Handled" screen or go home
          if (mounted) GoRouter.of(context).go('/home');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: AppColors.darkText), onPressed: () => context.pop()),
        title: Text('Daily Tracker', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        centerTitle: true,
        actions: [IconButton(icon: const Icon(Icons.calendar_month, color: AppColors.darkText), onPressed: () async {
          final picked = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime(2020), lastDate: DateTime.now());
          if (picked != null) setState(() => _selectedDate = picked);
        })],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date selector
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.paleGreen, borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () => setState(() => _selectedDate = _selectedDate.subtract(const Duration(days: 1))),
                      child: const Icon(Icons.chevron_left, color: AppColors.primaryGreen),
                    ),
                    const SizedBox(width: 12),
                    Text(DateFormat('MMMM d, yyyy').format(_selectedDate),
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () {
                        if (_selectedDate.isBefore(DateTime.now())) {
                          setState(() => _selectedDate = _selectedDate.add(const Duration(days: 1)));
                        }
                      },
                      child: const Icon(Icons.chevron_right, color: AppColors.primaryGreen),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('How are you feeling?', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            // Symptom Icons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _SymptomChip(icon: Icons.masks, label: 'Cough', selected: _cough, onTap: () => setState(() => _cough = !_cough)),
                _SymptomChip(icon: Icons.air, label: 'Wheeze', selected: _wheeze, onTap: () => setState(() => _wheeze = !_wheeze)),
                _SymptomChip(icon: Icons.sentiment_very_dissatisfied, label: 'Shortness', selected: _shortness, onTap: () => setState(() => _shortness = !_shortness)),
                _SymptomChip(icon: Icons.favorite_border, label: 'Tightness', selected: _tightness, onTap: () => setState(() => _tightness = !_tightness)),
              ],
            ),
            const SizedBox(height: 24),
            // Severity
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Severity', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: _severity >= 8 ? AppColors.lightRed : _severity >= 5 ? AppColors.lightYellow : AppColors.paleGreen,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text('Level ${_severity.round()}', style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _severity >= 8 ? AppColors.emergencyRed : _severity >= 5 ? AppColors.warningYellow : AppColors.primaryGreen,
                        )),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SliderTheme(
                    data: SliderThemeData(
                      activeTrackColor: _severity >= 8 ? AppColors.emergencyRed : _severity >= 5 ? AppColors.warningYellow : AppColors.primaryGreen,
                      inactiveTrackColor: Colors.grey.shade200,
                      thumbColor: _severity >= 8 ? AppColors.emergencyRed : _severity >= 5 ? AppColors.warningYellow : AppColors.primaryGreen,
                      overlayColor: AppColors.primaryGreen.withValues(alpha: 0.1),
                    ),
                    child: Slider(min: 1, max: 10, divisions: 9, value: _severity,
                      onChanged: (v) => setState(() => _severity = v)),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Mild', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                      ...List.generate(10, (i) => Text(
                        '${i + 1}',
                        style: TextStyle(
                          color: (i + 1) == _severity.round() ? AppColors.primaryGreen : AppColors.tertiaryText,
                          fontWeight: (i + 1) == _severity.round() ? FontWeight.w700 : FontWeight.w400,
                          fontSize: 12,
                        ),
                      )),
                      Text('Severe', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('What triggered it?', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: [
                _TriggerChip(icon: Icons.grass, label: 'Pollen', selected: _trigPollen, onTap: () => setState(() => _trigPollen = !_trigPollen)),
                _TriggerChip(icon: Icons.directions_run, label: 'Exercise', selected: _trigExercise, onTap: () => setState(() => _trigExercise = !_trigExercise)),
                _TriggerChip(icon: Icons.ac_unit, label: 'Cold', selected: _trigCold, onTap: () => setState(() => _trigCold = !_trigCold)),
                _TriggerChip(icon: Icons.psychology, label: 'Stress', selected: _trigStress, onTap: () => setState(() => _trigStress = !_trigStress)),
                _TriggerChip(icon: Icons.restaurant, label: 'Food', selected: _trigFood, onTap: () => setState(() => _trigFood = !_trigFood)),
                _TriggerChip(icon: Icons.smoking_rooms, label: 'Smoke', selected: _trigSmoke, onTap: () => setState(() => _trigSmoke = !_trigSmoke)),
              ],
            ),
            const SizedBox(height: 24),
            Text('Add Notes', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Any specific details about how you feel...',
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity, height: 56,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                child: const Text('Save Entry', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 24),
            // Recent Logs
            Text('Recent Logs', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            if (appState.symptoms.isNotEmpty) ...[
              ...appState.symptoms.take(3).map((s) => Dismissible(
                key: Key('symp_${s.id}'),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(color: AppColors.emergencyRed, borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                onDismissed: (_) {
                  if (s.id != null) _deleteLog(s.id!);
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    children: [
                      Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(color: AppColors.paleGreen, borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.calendar_today, color: AppColors.primaryGreen, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.date, style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text(s.symptomsList, style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      Container(
                        width: 32, height: 32,
                        decoration: BoxDecoration(
                          color: s.severity >= 7 ? AppColors.lightRed : s.severity >= 4 ? AppColors.lightYellow : AppColors.paleGreen,
                          shape: BoxShape.circle,
                        ),
                        child: Center(child: Text('${s.severity}', style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13,
                          color: s.severity >= 7 ? AppColors.emergencyRed : s.severity >= 4 ? AppColors.warningYellow : AppColors.primaryGreen,
                        ))),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () { if (s.id != null) _deleteLog(s.id!); },
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(color: AppColors.lightRed, borderRadius: BorderRadius.circular(6)),
                          child: const Icon(Icons.delete_outline, color: AppColors.emergencyRed, size: 18),
                        ),
                      ),
                    ],
                  ),
                ),
              )),
              Center(child: Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text('← Swipe left to delete', style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
              )),
            ],
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _SymptomChip extends StatelessWidget {
  final IconData icon; final String label; final bool selected; final VoidCallback onTap;
  const _SymptomChip({required this.icon, required this.label, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 60, height: 60,
            decoration: BoxDecoration(
              color: selected ? AppColors.primaryGreen : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: selected ? AppColors.primaryGreen : Colors.grey.shade300, width: 2),
            ),
            child: Icon(icon, color: selected ? Colors.white : AppColors.secondaryText, size: 26),
          ),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: selected ? FontWeight.w600 : FontWeight.w400, color: selected ? AppColors.primaryGreen : AppColors.secondaryText)),
        ],
      ),
    );
  }
}

class _TriggerChip extends StatelessWidget {
  final IconData icon; final String label; final bool selected; final VoidCallback onTap;
  const _TriggerChip({required this.icon, required this.label, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryGreen : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: selected ? AppColors.primaryGreen : Colors.grey.shade300),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: selected ? Colors.white : AppColors.secondaryText),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: selected ? Colors.white : AppColors.secondaryText)),
          ],
        ),
      ),
    );
  }
}

class _EmergencyCountdownDialog extends StatefulWidget {
  final VoidCallback onCancel;
  final VoidCallback onComplete;
  const _EmergencyCountdownDialog({required this.onCancel, required this.onComplete});
  @override
  State<_EmergencyCountdownDialog> createState() => _EmergencyCountdownDialogState();
}

class _EmergencyCountdownDialogState extends State<_EmergencyCountdownDialog> {
  int _seconds = 3;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Start Alarm Sound and Vibration
    FlutterRingtonePlayer().playAlarm(looping: true, volume: 1.0, asAlarm: true);
    Vibration.vibrate(pattern: [500, 500, 500, 500], repeat: 0);
    _startCountdown();
  }

  void _startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_seconds > 1) {
        setState(() => _seconds--);
      } else {
        timer.cancel();
        FlutterRingtonePlayer().stop();
        Vibration.cancel();
        _executeEmergencyAction();
        widget.onComplete();
      }
    });
  }

  Future<void> _executeEmergencyAction() async {
    final appState = context.read<AppState>();
    final primary = appState.emergencyContacts.where((c) => c.isPrimary).toList();
    final contact = primary.isNotEmpty ? primary.first : (appState.emergencyContacts.isNotEmpty ? appState.emergencyContacts.first : null);
    
    if (contact != null) {
      if (await Permission.sms.request().isGranted) {
        String locationText = 'Location unavailable';
        try {
          Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
          locationText = 'https://www.google.com/maps/search/?api=1&query=${position.latitude},${position.longitude}';
        } catch (e) {}

        String message = "🚨 SEVERE SYMPTOM ALERT 🚨\n\nI just logged severe asthma symptoms (Severity 8+).\n"
            "📍 Location: $locationText\n"
            "🕒 Time: ${DateFormat('HH:mm').format(DateTime.now())}";

        await SmsSender().sendSms(phoneNumber: contact.phone, message: message);
      }
      await EmergencyCallService.instance.makeDirectCall(contact.phone);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    FlutterRingtonePlayer().stop();
    Vibration.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.zero,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: const Color(0xFFCC0000),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 80),
              const SizedBox(height: 24),
              const Text('🆘 SEVERE ALERT ACTIVE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 32)),
              const SizedBox(height: 16),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 40),
                child: Text('Contacting emergency contacts and emergency services...',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 18)),
              ),
              const SizedBox(height: 48),
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 140, height: 140,
                    child: CircularProgressIndicator(
                      value: _seconds / 3,
                      strokeWidth: 10,
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white24),
                      backgroundColor: Colors.white,
                    ),
                  ),
                  Text('$_seconds', style: const TextStyle(color: Colors.white, fontSize: 64, fontWeight: FontWeight.w900)),
                ],
              ),
              const SizedBox(height: 64),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: SizedBox(
                  width: double.infinity, height: 60,
                  child: ElevatedButton(
                    onPressed: () {
                      _timer?.cancel();
                      FlutterRingtonePlayer().stop();
                      Vibration.cancel();
                      widget.onCancel();
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFFCC0000), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    child: const Text('CANCEL - I\'m OK', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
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
