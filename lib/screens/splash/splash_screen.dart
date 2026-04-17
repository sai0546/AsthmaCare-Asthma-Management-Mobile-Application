import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../utils/app_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _breathController;
  late AnimationController _fadeController;
  late Animation<double> _breathAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _breathController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);
    _breathAnimation = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(parent: _breathController, curve: Curves.easeInOut),
    );

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..forward();
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);

    _navigate();
  }

  Future<void> _navigate() async {
    await Future.delayed(const Duration(milliseconds: 3000));
    if (!mounted) return;
    final appState = context.read<AppState>();
    if (appState.isLoggedIn) {
      if (appState.hasEmergencyContact) {
        GoRouter.of(context).go('/home');
      } else {
        GoRouter.of(context).go('/emergency-contact-setup');
      }
    } else if (appState.hasSeenOnboarding) {
      GoRouter.of(context).go('/login');
    } else {
      GoRouter.of(context).go('/onboarding');
    }
  }

  @override
  void dispose() {
    _breathController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          color: Colors.white,
        ),
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 3),
              // Breathing Lung Animation
              AnimatedBuilder(
                animation: _breathAnimation,
                builder: (context, child) {
                  return CustomPaint(
                    size: const Size(200, 180),
                    painter: LungPainter(animationValue: _breathAnimation.value),
                  );
                },
              ),
              const SizedBox(height: 60),
              Text(
                'ASTHMA CARE',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: const Color(0xFF0F172A),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: const Text(
                  'Smart monitoring for safer breathing',
                  style: TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const Spacer(flex: 2),
              // Intent loading
              Column(
                children: [
                  SizedBox(
                    width: 40,
                    height: 4,
                    child: LinearProgressIndicator(
                      backgroundColor: Colors.grey.shade100,
                      valueColor: const AlwaysStoppedAnimation(AppColors.primaryGreen),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Initializing Clinical Engine...',
                    style: TextStyle(
                      color: Colors.grey.shade400,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              Text(
                'Version 2.5.7',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade300,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class LungPainter extends CustomPainter {
  final double animationValue;
  LungPainter({required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.fill;

    // Gradient for lungs
    final gradient = RadialGradient(
      colors: [
        AppColors.primaryGreen.withValues(alpha: 0.8),
        AppColors.primaryGreen.withValues(alpha: 0.4),
      ],
    );

    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCenter(center: center, width: size.width, height: size.height);
    paint.shader = gradient.createShader(rect);

    // Scale animation factor (0.9 to 1.1)
    final scale = 0.9 + (animationValue - 0.85) * (0.2 / 0.3); // Map 0.85-1.15 to 0.9-1.1

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    canvas.translate(-center.dx, -center.dy);

    // Draw Right Lung (Mirror of Left)
    _drawLungLobe(canvas, size, paint, true);
    // Draw Left Lung
    _drawLungLobe(canvas, size, paint, false);

    // Draw trachea (windpipe)
    final pipePaint = Paint()
      ..color = Colors.grey.shade200
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(size.width / 2, 0);
    path.lineTo(size.width / 2, size.height * 0.4);
    
    // Split
    path.moveTo(size.width / 2, size.height * 0.4);
    path.quadraticBezierTo(size.width * 0.45, size.height * 0.5, size.width * 0.3, size.height * 0.6);
    
    path.moveTo(size.width / 2, size.height * 0.4);
    path.quadraticBezierTo(size.width * 0.55, size.height * 0.5, size.width * 0.7, size.height * 0.6);
    
    canvas.drawPath(path, pipePaint);
    canvas.restore();
  }

  void _drawLungLobe(Canvas canvas, Size size, Paint paint, bool isRight) {
    final path = Path();
    final centerX = size.width / 2;
    final sideMultiplier = isRight ? 1 : -1;
    
    // Starting point at top of lobe
    path.moveTo(centerX + (20 * sideMultiplier), size.height * 0.4);
    
    // Lung shape curve
    path.quadraticBezierTo(
      centerX + (90 * sideMultiplier), size.height * 0.2,
      centerX + (90 * sideMultiplier), size.height * 0.65,
    );
    
    path.quadraticBezierTo(
      centerX + (80 * sideMultiplier), size.height * 0.95,
      centerX + (15 * sideMultiplier), size.height * 0.85,
    );
    
    path.quadraticBezierTo(
      centerX + (5 * sideMultiplier), size.height * 0.75,
      centerX + (20 * sideMultiplier), size.height * 0.4,
    );
    
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
