import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';
import '../../providers/app_state.dart';
import '../../services/notification_service.dart';
import '../../utils/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _isFingerprintLoading = false;
  bool _emergencyAgreement = false;
  bool _biometricAvailable = false;
  bool _isFingerprintEnabled = false;

  final LocalAuthentication _localAuth = LocalAuthentication();

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    final canCheck = await _localAuth.canCheckBiometrics;
    final isSupported = await _localAuth.isDeviceSupported();
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _biometricAvailable = canCheck && isSupported;
      _isFingerprintEnabled = prefs.getBool('fingerprintEnabled') ?? false;
      if (_isFingerprintEnabled) {
        _emailController.text = prefs.getString('fingerprintEmail') ?? '';
      }
    });
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_emergencyAgreement) {
      _showAgreementError();
      return;
    }
    setState(() => _isLoading = true);
    final error = await context.read<AppState>().login(_emailController.text.trim(), _passwordController.text);
    setState(() => _isLoading = false);
    if (error != null) {
      _showError(error);
    } else {
      _navigateNext();
    }
  }

  Future<void> _signInWithGoogle() async {
    if (!_emergencyAgreement) {
      _showAgreementError();
      return;
    }
    setState(() => _isGoogleLoading = true);
    final error = await context.read<AppState>().signInWithGoogle();
    setState(() => _isGoogleLoading = false);
    if (error != null) {
      _showError(error);
    } else {
      _navigateNext();
    }
  }

  Future<void> _loginWithBiometrics() async {
    if (!_isFingerprintEnabled) {
      _showBiometricSetupHint();
      return;
    }
    if (!_emergencyAgreement) {
      _showAgreementError();
      return;
    }

    setState(() => _isFingerprintLoading = true);
    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Authenticate to access AsthmaCare',
        options: const AuthenticationOptions(stickyAuth: true, biometricOnly: true),
      );

      if (authenticated) {
        final prefs = await SharedPreferences.getInstance();
        final email = prefs.getString('fingerprintEmail') ?? '';
        final pass = prefs.getString('fingerprintPass') ?? '';
        final error = await context.read<AppState>().login(email, pass);
        if (error != null) {
          _showError('Biometric login failed: $error');
        } else {
          _navigateNext();
        }
      }
    } catch (e) {
      _showError('Biometric error: $e');
    } finally {
      if (mounted) setState(() => _isFingerprintLoading = false);
    }
  }

  void _navigateNext() {
    final appState = context.read<AppState>();
    if (appState.hasEmergencyContact) {
      GoRouter.of(context).go('/home');
    } else {
      GoRouter.of(context).go('/emergency-contact-setup');
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: AppColors.emergencyRed));
  }

  void _showAgreementError() {
    _showError('Please agree to the emergency alert terms to continue.');
  }

  void _showBiometricSetupHint() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Setup Biometrics'),
        content: const Text('To use fingerprint login, please sign in with your email first and enable it in Profile Settings.'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 40),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: AppColors.primaryGreen.withValues(alpha: 0.1), shape: BoxShape.circle),
                    child: const Icon(Icons.lock_person_rounded, color: AppColors.primaryGreen, size: 40),
                  ),
                ),
                const SizedBox(height: 24),
                Center(child: Text('Clinical Access', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -1))),
                Center(child: Text('Secure Asthma Management Portal', style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.w600, fontSize: 13))),
                const SizedBox(height: 48),

                _Label('Email Address'),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(hintText: 'name@medical.com', prefixIcon: Icon(Icons.alternate_email)),
                  validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 20),

                _Label('Security Key'),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    hintText: '••••••••',
                    prefixIcon: const Icon(Icons.security_rounded),
                    suffixIcon: IconButton(onPressed: () => setState(() => _obscurePassword = !_obscurePassword), icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility)),
                  ),
                  validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 24),

                // Emergency Agreement
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: _emergencyAgreement ? AppColors.paleGreen : Colors.red.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(16), border: Border.all(color: _emergencyAgreement ? AppColors.primaryGreen : Colors.red.withValues(alpha: 0.1))),
                  child: Row(
                    children: [
                      Checkbox(value: _emergencyAgreement, activeColor: AppColors.primaryGreen, onChanged: (v) => setState(() => _emergencyAgreement = v ?? false)),
                      const Expanded(child: Text('I consent to automated clinical alerts and location sharing during respiratory emergencies.', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, height: 1.4))),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Main Login
                SizedBox(
                  width: double.infinity, height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.darkText, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('SECURE LOGIN', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                  ),
                ),
                const SizedBox(height: 16),

                // Social & Biometric Row
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isGoogleLoading ? null : _signInWithGoogle,
                        icon: const Icon(Icons.g_mobiledata, size: 32),
                        label: const Text('Google', style: TextStyle(fontWeight: FontWeight.w700)),
                        style: OutlinedButton.styleFrom(fixedSize: const Size.fromHeight(56), side: BorderSide(color: Colors.grey.shade200), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                      ),
                    ),
                    if (_biometricAvailable) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isFingerprintLoading ? null : _loginWithBiometrics,
                          icon: const Icon(Icons.fingerprint),
                          label: const Text('Touch ID', style: TextStyle(fontWeight: FontWeight.w700)),
                          style: OutlinedButton.styleFrom(fixedSize: const Size.fromHeight(56), side: BorderSide(color: Colors.grey.shade200), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                        ),
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 48),
                Center(
                  child: GestureDetector(
                    onTap: () => GoRouter.of(context).go('/signup'),
                    child: RichText(text: TextSpan(style: const TextStyle(color: AppColors.secondaryText, fontSize: 14), children: [
                      const TextSpan(text: "New patient? "),
                      TextSpan(text: "Establish Profile", style: TextStyle(color: AppColors.primaryGreen, fontWeight: FontWeight.w900)),
                    ])),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);
  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(text, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.secondaryText, letterSpacing: 0.5)));
  }
}
