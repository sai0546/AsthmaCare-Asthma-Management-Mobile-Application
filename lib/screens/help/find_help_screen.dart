import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../utils/app_theme.dart';

class FindHelpScreen extends StatefulWidget {
  const FindHelpScreen({super.key});

  @override
  State<FindHelpScreen> createState() => _FindHelpScreenState();
}

class _FindHelpScreenState extends State<FindHelpScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isConnected = true;
  bool _isChecking = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    _checkConnectivity();
    _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    await [
      Permission.location,
      Permission.bluetoothScan,
      Permission.bluetoothAdvertise,
      Permission.bluetoothConnect,
    ].request();
  }

  Future<void> _checkConnectivity() async {
    setState(() => _isChecking = true);
    final results = await Connectivity().checkConnectivity();
    // In connectivity_plus 6.x, checkConnectivity returns List<ConnectivityResult>
    bool connected = results.any((r) => r != ConnectivityResult.none);
    
    await Future.delayed(const Duration(milliseconds: 800)); // Smooth transition
    if (mounted) {
      setState(() {
        _isConnected = connected;
        _isChecking = false;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkText,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => GoRouter.of(context).go('/home'),
        ),
        title: const Text('NEARBY RELIEF', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
        centerTitle: true,
      ),
      body: _isChecking 
        ? const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen))
        : _isConnected ? _buildRadarUI() : _buildOfflineUI(),
    );
  }

  Widget _buildRadarUI() {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(24.0),
          child: Text(
            'Scanning for nearby AsthmaCare users with rescue inhalers...',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ),
        Expanded(
          child: Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Radar circles
                ...List.generate(3, (index) {
                  return AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      double progress = (_controller.value + (index / 3)) % 1.0;
                      return Container(
                        width: 300 * progress,
                        height: 300 * progress,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.primaryGreen.withOpacity(1.0 - progress),
                            width: 2,
                          ),
                        ),
                      );
                    },
                  );
                }),
                // Center Icon
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: AppColors.primaryGreen.withOpacity(0.5), blurRadius: 30, spreadRadius: 10),
                    ],
                  ),
                  child: const Icon(Icons.person_search, color: Colors.white, size: 40),
                ),
                // Mock found users
                _PositionedUser(delay: 0.1, angle: 45, distance: 100),
                _PositionedUser(delay: 0.5, angle: 160, distance: 80),
                _PositionedUser(delay: 0.8, angle: 280, distance: 120),
              ],
            ),
          ),
        ),
        _HelpGuideCard(),
        const SizedBox(height: 48),
      ],
    );
  }

  Widget _buildOfflineUI() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wifi_off_rounded, size: 80, color: AppColors.emergencyRed.withOpacity(0.5)),
            const SizedBox(height: 24),
            const Text(
              'No Network Connection',
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            const Text(
              'Nearby search requires an active internet connection to locate clinical assistance.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white60, fontSize: 14),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: 200,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _checkConnectivity,
                icon: const Icon(Icons.refresh),
                label: const Text('RETRY CONNECTION', style: TextStyle(fontWeight: FontWeight.w800)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(0.1),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PositionedUser extends StatelessWidget {
  final double delay, angle, distance;
  const _PositionedUser({required this.delay, required this.angle, required this.distance});

  @override
  Widget build(BuildContext context) {
    double rad = angle * math.pi / 180;
    return Transform.translate(
      offset: Offset(math.cos(rad) * distance, math.sin(rad) * distance),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
        child: const Icon(Icons.person, color: Colors.white, size: 16),
      ),
    );
  }
}

class _HelpGuideCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(24)),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: AppColors.primaryGreen, size: 20),
              SizedBox(width: 12),
              Text('How this works', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ],
          ),
          SizedBox(height: 12),
          Text(
            'This feature uses real-time geolocation to identify other users within a 5-minute walking distance who have consented to provide emergency rescue medication.',
            style: TextStyle(color: Colors.white60, fontSize: 13, height: 1.5),
          ),
        ],
      ),
    );
  }
}
