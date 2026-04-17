import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../utils/app_theme.dart';
import '../../services/biometric_service.dart';

class AccountSuccessScreen extends StatefulWidget {
  const AccountSuccessScreen({super.key});

  @override
  State<AccountSuccessScreen> createState() => _AccountSuccessScreenState();
}

class _AccountSuccessScreenState extends State<AccountSuccessScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..forward();
    _scaleAnimation = CurvedAnimation(parent: _controller, curve: Curves.elasticOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF0FFF4), Colors.white, Color(0xFFF0FFF4)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              children: [
                const Spacer(flex: 2),
                // Decorative particles
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Outer ring
                      Container(
                        width: 160,
                        height: 160,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primaryGreen.withValues(alpha: 0.1),
                        ),
                      ),
                      // Middle ring
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primaryGreen.withValues(alpha: 0.2),
                        ),
                      ),
                      // Inner circle
                      Container(
                        width: 80,
                        height: 80,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primaryGreen,
                        ),
                        child: const Icon(Icons.check, color: Colors.white, size: 40),
                      ),
                      // Decorative stars
                      Positioned(
                        top: 10,
                        left: 20,
                        child: Icon(Icons.auto_awesome, size: 16, color: AppColors.primaryGreen.withValues(alpha: 0.6)),
                      ),
                      Positioned(
                        bottom: 30,
                        right: 10,
                        child: Icon(Icons.circle, size: 8, color: AppColors.primaryGreen.withValues(alpha: 0.4)),
                      ),
                      Positioned(
                        top: 30,
                        right: 15,
                        child: Icon(Icons.circle, size: 6, color: Colors.grey.withValues(alpha: 0.3)),
                      ),
                      Positioned(
                        bottom: 20,
                        left: 30,
                        child: Icon(Icons.star, size: 14, color: AppColors.primaryGreen.withValues(alpha: 0.5)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                Text(
                  'Account Created\nSuccessfully!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Welcome to AsthmaCare. Your journey to better breathing starts here.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 15,
                    height: 1.5,
                  ),
                ),
                const Spacer(flex: 3),
                // Continue Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () async {
                      // Ask for biometric permission
                      final isSupported = await BiometricService.instance.isBiometricAvailable();
                      if (isSupported && mounted) {
                        final biometricType = await BiometricService.instance.getBiometricType();
                        await showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text('Enable $biometricType?', style: const TextStyle(fontWeight: FontWeight.bold)),
                            content: Text('Would you like to enable $biometricType login for faster access to your records?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('NOT NOW'),
                              ),
                              ElevatedButton(
                                onPressed: () async {
                                  final success = await BiometricService.instance.authenticate(
                                    reason: 'Confirm your identity to enable biometric login'
                                  );
                                  if (success) {
                                    await BiometricService.instance.setBiometricEnabled(true);
                                  }
                                  if (mounted) Navigator.pop(ctx);
                                },
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGreen),
                                child: const Text('ENABLE'),
                              ),
                            ],
                          ),
                        );
                      }
                      if (mounted) GoRouter.of(context).go('/emergency-contact-setup');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('CONTINUE TO DASHBOARD', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
