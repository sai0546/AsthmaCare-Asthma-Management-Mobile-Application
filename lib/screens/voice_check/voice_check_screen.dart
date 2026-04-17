import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:audio_streamer/audio_streamer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:math';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../services/breathing_analysis_service.dart';
import '../../services/emergency_call_service.dart';
import '../../utils/app_theme.dart';

class VoiceCheckScreen extends StatefulWidget {
  const VoiceCheckScreen({super.key});
  @override
  State<VoiceCheckScreen> createState() => _VoiceCheckScreenState();
}

class _VoiceCheckScreenState extends State<VoiceCheckScreen>
    with TickerProviderStateMixin {
  // ── State ────────────────────────────────────────────────────────
  bool _isRecording = false;
  bool _hasResult = false;
  bool _isAnalyzing = false;
  bool _permissionDenied = false;
  bool _showEmergencyOverlay = false;
  bool _showMetrics = false;
  bool _signalDetected = true;

  int _breathingRate = 0;
  String _status = '';
  int _severityScore = 0;
  String _pattern = '';
  double _confidence = 0.0;
  int _recordingSeconds = 0;
  static const int _recordingDuration = 10;

  String _emergencyContactName = '';
  String _emergencyContactPhone = '';

  // ── Per-patient dynamic metrics (all populated fresh each run) ───
  Map<String, double> _detailedMetrics = {};

  // ── Countdown Timer ──────────────────────────────────────────────
  Timer? _countdownTimer;
  int _countdown = 3;
  bool _callInitiated = false;

  // ── Animation ────────────────────────────────────────────────────
  late AnimationController _pulseController;
  late AnimationController _progressController;

  // ── Audio ────────────────────────────────────────────────────────
  final AudioStreamer _audioStreamer = AudioStreamer();
  StreamSubscription<List<double>>? _audioSubscription;
  final List<double> _audioLevels = List.generate(40, (_) => 0.02);
  final List<double> _rawDbSamples = [];
  double _currentDb = -60.0;
  int _totalSamplesProcessed = 0;
  List<double> _pcmBuffer = [];
  static const int _samplesPerAmplitude = 4410;

  @override
  void initState() {
    super.initState();
    _requestPermissions();
    _pulseController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
    _progressController = AnimationController(
        vsync: this, duration: Duration(seconds: _recordingDuration));
    _audioStreamer.sampleRate = 44100;
  }

  Future<void> _requestPermissions() async {
    await [
      Permission.microphone,
      Permission.phone,
    ].request();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pulseController.dispose();
    _progressController.dispose();
    _audioSubscription?.cancel();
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

  void _deleteAssessment(int id) {
    context.read<AppState>().removeVoiceAssessment(id);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Assessment removed'), backgroundColor: AppColors.secondaryText),
    );
  }

  double _computeDbFromPcm(List<double> samples) {
    if (samples.isEmpty) return -60.0;
    double sumSq = 0;
    for (final s in samples) sumSq += s * s;
    final rms = sqrt(sumSq / samples.length);
    if (rms < 1e-10) return -60.0;
    return (20.0 * log(rms) / ln10).clamp(-60.0, 0.0);
  }

  Future<void> _startRecording() async {
    final micStatus = await Permission.microphone.request();
    if (!micStatus.isGranted) {
      setState(() => _permissionDenied = true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Microphone permission denied. Enable in Settings.'),
        backgroundColor: AppColors.emergencyRed,
        duration: Duration(seconds: 5),
      ));
      return;
    }

    _rawDbSamples.clear();
    _pcmBuffer.clear();
    _totalSamplesProcessed = 0;
    for (int i = 0; i < _audioLevels.length; i++) _audioLevels[i] = 0.02;

    setState(() {
      _isRecording = true;
      _isAnalyzing = false;
      _hasResult = false;
      _recordingSeconds = 0;
      _showEmergencyOverlay = false;
      _showMetrics = false;
      _permissionDenied = false;
      _signalDetected = true;
      _currentDb = -60.0;
      _detailedMetrics = {};
    });

    try {
      _audioSubscription = _audioStreamer.audioStream.listen(
        (List<double> pcmSamples) {
          if (!_isRecording || !mounted) return;
          _pcmBuffer.addAll(pcmSamples);
          _totalSamplesProcessed += pcmSamples.length;
          while (_pcmBuffer.length >= _samplesPerAmplitude) {
            final chunk = _pcmBuffer.sublist(0, _samplesPerAmplitude);
            _pcmBuffer = _pcmBuffer.sublist(_samplesPerAmplitude);
            final db = _computeDbFromPcm(chunk);
            _rawDbSamples.add(db);
            final norm = ((db + 60) / 60).clamp(0.0, 1.0);
            setState(() {
              _currentDb = db;
              for (int i = 0; i < _audioLevels.length - 1; i++) {
                _audioLevels[i] = _audioLevels[i + 1];
              }
              _audioLevels[_audioLevels.length - 1] = norm;
            });
          }
        },
        onError: (Object error) => debugPrint('Audio stream error: $error'),
      );
    } catch (e) {
      debugPrint('Failed to start audio stream: $e');
      setState(() => _isRecording = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Microphone error: $e'),
          backgroundColor: AppColors.emergencyRed));
      return;
    }

    _progressController.forward(from: 0);
    for (int i = 0; i < _recordingDuration; i++) {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted || !_isRecording) return;
      setState(() => _recordingSeconds = i + 1);
    }

    _audioSubscription?.cancel();
    _audioSubscription = null;
    if (!mounted) return;

    setState(() {
      _isRecording = false;
      _isAnalyzing = true;
    });

    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;

    final result = BreathingAnalysisService.analyze(_rawDbSamples);

    setState(() {
      _isAnalyzing = false;
      _hasResult = true;
      _breathingRate = result.breathingRate;
      _status = result.status;
      _severityScore = result.severity;
      _pattern = result.pattern;
      _confidence = result.confidence;
      _detailedMetrics = Map<String, double>.from(result.metrics);
      _signalDetected = result.signalDetected;
    });

    if (result.signalDetected && result.breathingRate > 0) {
      final appState = context.read<AppState>();
      await appState.addVoiceAssessment(VoiceAssessment(
        userId: appState.currentUser!.id!,
        date: DateTime.now().toIso8601String(),
        breathingRate: result.breathingRate,
        severityScore: result.severity,
        status: result.status,
      ));
      if (!mounted) return;
      if (result.severity >= 8) {
        final contacts =
            appState.emergencyContacts.where((c) => c.isPrimary).toList();
        if (contacts.isNotEmpty) {
          setState(() {
            _showEmergencyOverlay = true;
            _emergencyContactName = contacts.first.name;
            _emergencyContactPhone = contacts.first.phone;
            _startCountdown();
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('HIGH breathing rate! Set up emergency contacts.'),
              backgroundColor: AppColors.emergencyRed,
              duration: Duration(seconds: 5)));
        }
      } else if (result.severity >= 5) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(result.pattern),
            backgroundColor: AppColors.warningYellow,
            duration: const Duration(seconds: 4)));
      }
    }
  }

  Future<void> _callContact(String phone) async {
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Color _statusColor() {
    switch (_status) {
      case 'Normal': return AppColors.primaryGreen;
      case 'Elevated': return AppColors.warningYellow;
      case 'High': return const Color(0xFFFF8C00);
      case 'No Signal':
      case 'No Data': return AppColors.secondaryText;
      default: return AppColors.emergencyRed;
    }
  }

  // ── Metric helpers ───────────────────────────────────────────────
  double _m(String key) => _detailedMetrics[key] ?? 0.0;

  String _qualityLabel(double v, List<double> thresholds, List<String> labels) {
    for (int i = 0; i < thresholds.length; i++) {
      if (v < thresholds[i]) return labels[i];
    }
    return labels.last;
  }

  Color _qualityColor(double v, List<double> thresholds) {
    if (thresholds.length >= 2) {
      if (v < thresholds[0]) return AppColors.primaryGreen;
      if (v < thresholds[1]) return AppColors.warningYellow;
    }
    return AppColors.emergencyRed;
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final lastAssessment = appState.latestVoiceAssessment;
    final history = appState.voiceAssessments;

    return Stack(children: [
      Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppColors.darkText),
              onPressed: () => context.pop()),
          title: Text('Breathing Check',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700)),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(children: [
            const SizedBox(height: 16),
            _buildInstructions(),
            if (_permissionDenied) ...[
              const SizedBox(height: 12),
              _buildPermissionWarning(),
            ],
            const SizedBox(height: 24),
            if (_isRecording) ...[
              _buildWaveform(),
              const SizedBox(height: 8),
              _buildProgressBar(),
              const SizedBox(height: 16),
            ],
            if (_isAnalyzing) ...[
              _buildAnalyzingCard(),
              const SizedBox(height: 16),
            ],
            _buildMicButton(),
            const SizedBox(height: 32),
            if (_hasResult && !_signalDetected) ...[
              _buildNoSignalCard(),
              const SizedBox(height: 16),
            ],
            if (_hasResult && _signalDetected) ...[
              _buildResultCard(),
              const SizedBox(height: 16),
            ],
            if (!_hasResult && !_isRecording && !_isAnalyzing && lastAssessment != null)
              _buildLastAssessment(lastAssessment),
            if (history.length > 1) ...[
              const SizedBox(height: 24),
              _buildHistory(history),
            ],
            const SizedBox(height: 24),
            _buildGuide(),
            const SizedBox(height: 32),
          ]),
        ),
      ),
      if (_showEmergencyOverlay) _buildEmergencyOverlay(),
    ]);
  }

  // ── UI Widgets ───────────────────────────────────────────────────

  Widget _buildInstructions() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: AppColors.primaryGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.mic,
                    color: AppColors.primaryGreen, size: 20)),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('Advanced AI Breathing Analysis',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  Text('12-parameter DSP engine • real microphone',
                      style: Theme.of(context).textTheme.bodySmall),
                ])),
          ]),
          const SizedBox(height: 12),
          Text('Record $_recordingDuration seconds of breathing:',
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 8),
          _instructionRow('1', 'Hold phone 6 inches from your mouth'),
          _instructionRow('2', 'Breathe normally and steadily'),
          _instructionRow('3', 'Keep mic uncovered — blocked mic = no signal'),
          _instructionRow('4', 'Stay still — avoid talking or coughing'),
        ]),
      );

  Widget _buildPermissionWarning() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: AppColors.lightRed, borderRadius: BorderRadius.circular(12)),
        child: const Row(children: [
          Icon(Icons.mic_off, color: AppColors.emergencyRed, size: 20),
          SizedBox(width: 10),
          Expanded(
              child: Text(
                  'Microphone permission required. Go to Settings → Apps → AsthmaCare → Permissions.',
                  style: TextStyle(
                      fontSize: 12,
                      color: AppColors.emergencyRed,
                      fontWeight: FontWeight.w500))),
        ]),
      );

  Widget _buildWaveform() => Container(
        height: 110,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: AppColors.emergencyRed.withValues(alpha: 0.3))),
        child: Column(children: [
          Row(children: [
            Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                    color: AppColors.emergencyRed, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text('LIVE MIC • ${_rawDbSamples.length} readings',
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.emergencyRed)),
            const Spacer(),
            Text('${_currentDb.toStringAsFixed(1)} dBFS',
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.secondaryText)),
          ]),
          const SizedBox(height: 6),
          Expanded(
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: _audioLevels.map((level) {
                    return AnimatedContainer(
                        duration: const Duration(milliseconds: 80),
                        width: 4,
                        height: 4 + level * 55,
                        decoration: BoxDecoration(
                            color: level > 0.5
                                ? AppColors.emergencyRed
                                    .withValues(alpha: 0.6 + level * 0.4)
                                : level > 0.2
                                    ? AppColors.warningYellow
                                        .withValues(alpha: 0.5 + level)
                                    : AppColors.primaryGreen
                                        .withValues(alpha: 0.4 + level),
                            borderRadius: BorderRadius.circular(2)));
                  }).toList())),
        ]),
      );

  Widget _buildProgressBar() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                  value: _recordingSeconds / _recordingDuration,
                  minHeight: 8,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: const AlwaysStoppedAnimation(
                      AppColors.emergencyRed))),
          const SizedBox(height: 6),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Recording from microphone...',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.emergencyRed)),
            Text('$_recordingSeconds / $_recordingDuration sec',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.secondaryText)),
          ]),
        ]),
      );

  Widget _buildAnalyzingCard() => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(children: [
          const CircularProgressIndicator(
              color: AppColors.primaryPurple, strokeWidth: 3),
          const SizedBox(height: 16),
          const Text('Running 12-parameter analysis...',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          const SizedBox(height: 4),
          Text(
              'Processing ${_rawDbSamples.length} amplitude readings from $_totalSamplesProcessed PCM samples',
              style: const TextStyle(
                  fontSize: 11, color: AppColors.secondaryText)),
        ]),
      );

  Widget _buildMicButton() => Center(
        child: GestureDetector(
          onTap: (_isRecording || _isAnalyzing) ? null : _startRecording,
          child: AnimatedBuilder(
              animation: _pulseController,
              builder: (ctx, child) {
                final scale =
                    _isRecording ? 1.0 + _pulseController.value * 0.1 : 1.0;
                return Transform.scale(
                    scale: scale,
                    child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isRecording
                              ? AppColors.emergencyRed
                              : _isAnalyzing
                                  ? AppColors.primaryPurple
                                  : AppColors.primaryGreen,
                          boxShadow: [
                            BoxShadow(
                                color: (_isRecording
                                        ? AppColors.emergencyRed
                                        : AppColors.primaryGreen)
                                    .withValues(alpha: 0.3),
                                blurRadius: 20,
                                spreadRadius: _isRecording ? 8 : 2)
                          ],
                        ),
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                  _isRecording
                                      ? Icons.stop
                                      : _isAnalyzing
                                          ? Icons.analytics
                                          : Icons.mic,
                                  color: Colors.white,
                                  size: 48),
                              const SizedBox(height: 4),
                              Text(
                                  _isRecording
                                      ? 'RECORDING...'
                                      : _isAnalyzing
                                          ? 'ANALYZING...'
                                          : 'TAP TO START',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600)),
                            ])));
              }),
        ),
      );

  Widget _buildNoSignalCard() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: AppColors.secondaryText.withValues(alpha: 0.3),
                width: 2)),
        child: Column(children: [
          const Icon(Icons.mic_off, color: AppColors.secondaryText, size: 48),
          const SizedBox(height: 12),
          Text('No Breathing Signal Detected',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(_pattern,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.secondaryText),
              textAlign: TextAlign.center),
          if (_detailedMetrics.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(10)),
                child: Column(children: [
                  _metricRow('Noise Floor',
                      '${(_m('noiseFloor') * 100).toStringAsFixed(1)}%'),
                  _metricRow('Noise StdDev',
                      '${_m('noiseStdDev').toStringAsFixed(4)}'),
                  _metricRow('Max Above Noise',
                      '${(_m('maxSignalAboveNoise') * 100).toStringAsFixed(2)}%'),
                  _metricRow(
                      'SNR', '${(_m('snr') * 100).toStringAsFixed(2)}%'),
                  _metricRow('Avg. Volume',
                      '${_m('avgDb').toStringAsFixed(1)} dBFS'),
                  _metricRow('Samples', '${_rawDbSamples.length}'),
                ])),
          ],
          const SizedBox(height: 16),
          const Text(
              'Tips:\n• Make sure microphone is not covered\n• Breathe audibly near the phone\n• Try in a quieter environment\n• Hold phone closer to your mouth',
              style: TextStyle(
                  fontSize: 12, color: AppColors.darkText, height: 1.5)),
        ]),
      );

  Widget _buildResultCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border:
              Border.all(color: _statusColor().withValues(alpha: 0.3), width: 2)),
      child: Column(children: [
        // ── Header row ──────────────────────────────────────────────
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Assessment Result',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: (_confidence >= 0.5
                          ? AppColors.primaryGreen
                          : AppColors.warningYellow)
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8)),
              child: Text('${(_confidence * 100).toStringAsFixed(0)}% conf.',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _confidence >= 0.5
                          ? AppColors.primaryGreen
                          : AppColors.warningYellow))),
        ]),
        const SizedBox(height: 16),

        // ── Main 3 values ────────────────────────────────────────────
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          _resultItem('Rate', '$_breathingRate/min', _statusColor()),
          _resultItem('Status', _status, _statusColor()),
          _resultItem('Severity', '$_severityScore/10', _statusColor()),
        ]),
        const SizedBox(height: 12),

        // ── Pattern banner ───────────────────────────────────────────
        Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: _statusColor().withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              Icon(
                  _severityScore >= 8
                      ? Icons.emergency
                      : _severityScore >= 5
                          ? Icons.warning
                          : Icons.check_circle,
                  color: _statusColor(),
                  size: 18),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(_pattern,
                      style: TextStyle(
                          fontSize: 12, color: _statusColor()))),
            ])),
        const SizedBox(height: 10),

        // ── Clinical advice ──────────────────────────────────────────
        Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.medical_information,
                  color: AppColors.primaryBlue, size: 16),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(
                      _severityScore >= 8
                          ? 'Use rescue inhaler immediately. Contact emergency services.'
                          : _severityScore >= 5
                              ? 'Monitor breathing closely. Use rescue inhaler if symptoms worsen.'
                              : 'Breathing within normal range. Continue regular monitoring.',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.darkText))),
            ])),
        const SizedBox(height: 10),

        // ── Show/Hide Details toggle ─────────────────────────────────
        GestureDetector(
          onTap: () => setState(() => _showMetrics = !_showMetrics),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(_showMetrics ? Icons.expand_less : Icons.expand_more,
                color: AppColors.primaryPurple, size: 18),
            Text(_showMetrics ? 'Hide Details' : 'Show Analysis Details',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryPurple)),
          ]),
        ),

        // ── Dynamic Analysis Details (per-patient, fully live) ───────
        if (_showMetrics && _detailedMetrics.isNotEmpty) ...[
          const SizedBox(height: 14),
          _buildDynamicDetailsPanel(),
        ],
      ]),
    );
  }

  /// All values here are 100% dynamic — computed fresh from this patient's
  /// actual microphone input. No hardcoded defaults.
  Widget _buildDynamicDetailsPanel() {
    // --- Derived display values from real metrics ---
    final signalPct = (_m('signalStrength') * 100);
    final snrPct = (_m('snr') * 100);
    final noiseFloorPct = (_m('noiseFloor') * 100);
    final avgDb = _m('avgDb');
    final dynamicRangeDb = _m('dynamicRange');
    final rmsEnergy = _m('rmsEnergy');

    final peakCount = _m('peakCount').toInt();
    final rateA = _m('rateFromPeaks');
    final rateB = _m('rateFromIntervals');
    final rateC = _m('rateFromAutocorr');
    final fusedRate = _m('weightedRate');

    final rhythmPct = (_m('rhythmConsistency') * 100);
    final breathingCV = _m('breathingCV');
    final ieRatio = _m('ieRatio');
    final ieSymmetry = _m('ieSymmetry') * 100;
    final amd = _m('amd') * 100;

    final specEntropy = _m('spectralEntropy');
    final apEn = _m('approximateEntropy');
    final hurst = _m('hurstExponent');
    final zcr = _m('zeroCrossingRate') * 100;
    final kurtosis = _m('kurtosis');
    final skewness = _m('skewness');
    final variance = _m('amplitudeVariance');

    // --- Quality interpretations (all computed from real signal) ---
    final rhythmLabel = _qualityLabel(rhythmPct, [40, 65, 80], ['Irregular', 'Moderate', 'Good', 'Excellent']);
    final rhythmColor = _qualityLabel(rhythmPct, [40, 65], ['red', 'yellow', 'green']) == 'green'
        ? AppColors.primaryGreen
        : rhythmPct < 40 ? AppColors.emergencyRed : AppColors.warningYellow;

    final entropyLabel = _qualityLabel(specEntropy, [0.4, 0.60, 0.75], ['Periodic', 'Regular', 'Varied', 'Chaotic']);
    final entropyColor = specEntropy < 0.55 ? AppColors.primaryGreen
        : specEntropy < 0.70 ? AppColors.warningYellow : AppColors.emergencyRed;

    final hurstLabel = hurst >= 0.45 && hurst <= 0.80 ? 'Normal Persistence'
        : hurst < 0.45 ? 'Anti-persistent' : 'Over-persistent';
    final hurstColor = hurst >= 0.45 && hurst <= 0.80 ? AppColors.primaryGreen
        : AppColors.warningYellow;

    final apEnLabel = apEn < 0.3 ? 'Very Regular' : apEn < 0.6 ? 'Regular' : apEn < 1.0 ? 'Moderate' : 'Complex';
    final apEnColor = apEn < 0.6 ? AppColors.primaryGreen
        : apEn < 1.0 ? AppColors.warningYellow : AppColors.emergencyRed;

    final ieLabel = ieRatio >= 0.3 && ieRatio <= 0.6 ? 'Normal (≈1:2)'
        : ieRatio > 0.7 ? 'Obstructed' : 'Short Inspiration';
    final ieColor = ieRatio >= 0.3 && ieRatio <= 0.6 ? AppColors.primaryGreen
        : ieRatio > 0.7 ? AppColors.emergencyRed : AppColors.warningYellow;

    final kurtLabel = kurtosis < 4 ? 'Normal' : kurtosis < 7 ? 'Moderate peaks' : 'High peaks (spikes)';
    final kurtColor = kurtosis < 4 ? AppColors.primaryGreen
        : kurtosis < 7 ? AppColors.warningYellow : AppColors.emergencyRed;

    final zcrLabel = zcr < 15 ? 'Low' : zcr < 35 ? 'Moderate' : 'High (wheeze?)';
    final zcrColor = zcr < 35 ? AppColors.primaryGreen : AppColors.warningYellow;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: AppColors.primaryPurple.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: AppColors.primaryPurple.withValues(alpha: 0.12))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // ── Section 1: Signal Quality ────────────────────────────────
        _sectionHeader('📡 Signal Quality', Icons.signal_cellular_alt),
        _metricRowColored('Signal Strength',
            '${signalPct.toStringAsFixed(1)}%',
            signalPct > 50 ? AppColors.primaryGreen : AppColors.warningYellow),
        _metricRowColored('SNR (Signal/Noise)',
            '${snrPct.toStringAsFixed(1)}%',
            snrPct > 20 ? AppColors.primaryGreen : AppColors.warningYellow),
        _metricRow('Noise Floor', '${noiseFloorPct.toStringAsFixed(1)}%'),
        _metricRow('Avg Volume', '${avgDb.toStringAsFixed(1)} dBFS'),
        _metricRow('Dynamic Range', '${dynamicRangeDb.toStringAsFixed(1)} dB'),
        _metricRow('RMS Energy', rmsEnergy.toStringAsFixed(4)),
        _metricRow('Amplitude Readings', '${_rawDbSamples.length}'),
        _metricRow('PCM Samples', '$_totalSamplesProcessed'),
        const SizedBox(height: 10),

        // ── Section 2: Breathing Rate Estimators ─────────────────────
        _sectionHeader('💨 Breathing Rate Estimators', Icons.speed),
        _metricRow('Peaks Detected', '$peakCount breaths'),
        _metricRow('Rate (Peak Count)', '${rateA.toStringAsFixed(1)}/min'),
        _metricRow('Rate (IPI Method)', '${rateB.toStringAsFixed(1)}/min'),
        _metricRow('Rate (Autocorrelation)', '${rateC.toStringAsFixed(1)}/min'),
        _metricRowColored('Fused Final Rate', '${fusedRate.toStringAsFixed(1)}/min',
            AppColors.primaryPurple),
        const SizedBox(height: 10),

        // ── Section 3: Rhythm & Pattern ──────────────────────────────
        _sectionHeader('🫁 Rhythm & Pattern', Icons.graphic_eq),
        _metricRowColored(
            'Rhythm Consistency', '${rhythmPct.toStringAsFixed(1)}% — $rhythmLabel', rhythmColor),
        _metricRow('Breathing CV', '${(breathingCV * 100).toStringAsFixed(1)}%'),
        _metricRowColored('I:E Ratio', '${ieRatio.toStringAsFixed(2)} — $ieLabel', ieColor),
        _metricRow('I:E Symmetry', '${ieSymmetry.toStringAsFixed(1)}%'),
        _metricRow('Breath Depth (AMD)', '${amd.toStringAsFixed(1)}%'),
        const SizedBox(height: 10),

        // ── Section 4: Signal Complexity ─────────────────────────────
        _sectionHeader('🧠 Signal Complexity', Icons.psychology),
        _metricRowColored(
            'Spectral Entropy', '${specEntropy.toStringAsFixed(3)} — $entropyLabel', entropyColor),
        _metricRowColored(
            'Approx. Entropy', '${apEn.toStringAsFixed(3)} — $apEnLabel', apEnColor),
        _metricRowColored(
            'Hurst Exponent', '${hurst.toStringAsFixed(3)} — $hurstLabel', hurstColor),
        _metricRowColored(
            'Zero-Cross Rate', '${zcr.toStringAsFixed(1)}% — $zcrLabel', zcrColor),
        _metricRowColored(
            'Kurtosis', '${kurtosis.toStringAsFixed(2)} — $kurtLabel', kurtColor),
        _metricRow('Skewness', skewness.toStringAsFixed(3)),
        _metricRow('Amplitude Variance', variance.toStringAsFixed(5)),
        const SizedBox(height: 4),

        // ── Confidence bar ───────────────────────────────────────────
        const Divider(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('AI Confidence Score',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.secondaryText)),
          Text('${(_confidence * 100).toStringAsFixed(0)}%',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _confidence >= 0.65
                      ? AppColors.primaryGreen
                      : AppColors.warningYellow)),
        ]),
        const SizedBox(height: 4),
        ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
                value: _confidence,
                minHeight: 6,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(
                    _confidence >= 0.65
                        ? AppColors.primaryGreen
                        : AppColors.warningYellow))),
      ]),
    );
  }

  Widget _buildLastAssessment(VoiceAssessment last) {
    final c = last.status == 'Normal'
        ? AppColors.primaryGreen
        : last.status == 'Elevated'
            ? AppColors.warningYellow
            : AppColors.emergencyRed;
    return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(children: [
          Text('Last Assessment',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            _resultItem('Rate', '${last.breathingRate}/min', c),
            _resultItem('Status', last.status, c),
            _resultItem('Score', '${last.severityScore}/10', c),
          ]),
        ]));
  }

  Widget _buildHistory(List<VoiceAssessment> history) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('History',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            Text('${history.length} checks',
                style: Theme.of(context).textTheme.bodySmall),
          ]),
          const SizedBox(height: 8),
          ...history.take(5).map((a) {
            final aColor = a.status == 'Normal'
                ? AppColors.primaryGreen
                : a.status == 'Elevated'
                    ? AppColors.warningYellow
                    : AppColors.emergencyRed;
            return Dismissible(
                key: Key('voice_${a.id}'),
                direction: DismissDirection.endToStart,
                background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    margin: const EdgeInsets.only(bottom: 6),
                    decoration: BoxDecoration(
                        color: AppColors.emergencyRed,
                        borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.delete, color: Colors.white)),
                onDismissed: (_) {
                  if (a.id != null) _deleteAssessment(a.id!);
                },
                child: Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12)),
                    child: Row(children: [
                      Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                              color: aColor, shape: BoxShape.circle)),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(
                              a.date.substring(0, min(16, a.date.length)),
                              style: const TextStyle(fontSize: 12))),
                      Text('${a.breathingRate}/min',
                          style: TextStyle(
                              fontWeight: FontWeight.w600, color: aColor)),
                      const SizedBox(width: 8),
                      Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                              color: aColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6)),
                          child: Text(a.status,
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: aColor))),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () { if (a.id != null) _deleteAssessment(a.id!); },
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(color: AppColors.lightRed, borderRadius: BorderRadius.circular(6)),
                          child: const Icon(Icons.delete_outline, color: AppColors.emergencyRed, size: 16),
                        ),
                      ),
                    ])));
          }),
          Center(child: Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text('← Swipe left to delete', style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
          )),
        ],
      );

  Widget _buildGuide() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Understanding Results',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          _guideRow('12–16/min', 'Resting Normal', AppColors.primaryGreen),
          const SizedBox(height: 8),
          _guideRow('16–20/min', 'Active Normal', AppColors.primaryGreen),
          const SizedBox(height: 8),
          _guideRow('20–24/min', 'Elevated', AppColors.warningYellow),
          const SizedBox(height: 8),
          _guideRow('24–28/min', 'High', const Color(0xFFFF8C00)),
          const SizedBox(height: 8),
          _guideRow('>28/min', 'High Risk', AppColors.emergencyRed),
          const SizedBox(height: 12),
          Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: AppColors.primaryPurple.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(10)),
              child: const Row(children: [
                Icon(Icons.analytics, color: AppColors.primaryPurple, size: 16),
                SizedBox(width: 8),
                Expanded(
                    child: Text(
                        'Uses 12-parameter DSP: rate fusion, spectral entropy, Hurst exponent, I:E ratio, kurtosis, ApEn and more.',
                        style: TextStyle(
                            fontSize: 11,
                            color: AppColors.primaryPurple))),
              ])),
        ]),
      );

  Widget _buildEmergencyOverlay() => Material(
        color: Colors.transparent,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFF0000), Color(0xFFCC0000), Color(0xFF990000)])),
          child: SafeArea(
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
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
                                    shape: BoxShape.circle),
                                child: const Icon(Icons.close,
                                    color: Colors.white, size: 24))))),
                const Spacer(),
                const Icon(Icons.warning_amber_rounded,
                    color: Colors.white, size: 80),
                const SizedBox(height: 16),
                const Text('HIGH BREATHING RATE',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1)),
                const SizedBox(height: 12),
                Text('Rate: $_breathingRate/min • Severity: $_severityScore/10',
                    style: const TextStyle(color: Colors.white70, fontSize: 16)),
                const SizedBox(height: 8),
                const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 40),
                    child: Text('Use rescue inhaler immediately.',
                        style: TextStyle(color: Colors.white60, fontSize: 13),
                        textAlign: TextAlign.center)),
                const SizedBox(height: 30),
                if (!_callInitiated)
                  Text(
                    _emergencyContactName.isNotEmpty
                        ? 'Calling $_emergencyContactName in $_countdown...'
                        : 'Auto-calling 911 in $_countdown...',
                    style: const TextStyle(color: Colors.amber, fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                const SizedBox(height: 10),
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
                              BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.3),
                                  blurRadius: 30,
                                  spreadRadius: 5)
                            ]),
                        child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.call,
                                  color: Color(0xFFFF0000), size: 56),
                              SizedBox(height: 4),
                              Text('CALL NOW',
                                  style: TextStyle(
                                      color: Color(0xFFFF0000),
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14)),
                            ]))),
                const SizedBox(height: 20),
                Text(
                    _emergencyContactName.isNotEmpty
                        ? 'Call $_emergencyContactName'
                        : 'Call 911',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
                const Spacer(),
                Padding(
                    padding: const EdgeInsets.only(bottom: 32),
                    child: GestureDetector(
                        onTap: _hideEmergencyOverlay,
                        child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 32, vertical: 14),
                            decoration: BoxDecoration(
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.5),
                                    width: 2),
                                borderRadius: BorderRadius.circular(30)),
                            child: const Text("I'M OKAY - DISMISS",
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16))))),
              ])),
        ),
      );

  // ── Small reusable widgets ───────────────────────────────────────

  Widget _sectionHeader(String title, IconData icon) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [
          Icon(icon, size: 14, color: AppColors.primaryPurple),
          const SizedBox(width: 6),
          Text(title,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryPurple)),
        ]),
      );

  Widget _instructionRow(String n, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [
          Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                  color: AppColors.primaryGreen, shape: BoxShape.circle),
              child: Center(
                  child: Text(n,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)))),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ]),
      );

  Widget _resultItem(String label, String value, Color color) => Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: color)),
          const SizedBox(height: 4),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      );

  Widget _metricRow(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.secondaryText)),
          Text(value,
              style: const TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      );

  Widget _metricRowColored(String label, String value, Color color) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.secondaryText)),
              Text(value,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: color)),
            ]),
      );

  Widget _guideRow(String range, String label, Color color) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: color.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Text(range,
              style:
                  TextStyle(fontWeight: FontWeight.w600, color: color)),
          const Spacer(),
          Text(label,
              style: TextStyle(fontWeight: FontWeight.w500, color: color)),
        ]),
      );
}
