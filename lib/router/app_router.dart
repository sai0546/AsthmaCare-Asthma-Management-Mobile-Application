import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../providers/app_state.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/auth/account_success_screen.dart';
import '../screens/emergency_contact/emergency_contact_setup_screen.dart';
import '../screens/home/main_shell.dart';
import '../screens/home/home_screen.dart';
import '../screens/symptoms/symptom_screen.dart';
import '../screens/medications/medication_screen.dart';
import '../screens/peak_flow/peak_flow_screen.dart';
import '../screens/emergency/emergency_screen.dart';
import '../screens/food_safety/food_safety_screen.dart';
import '../screens/voice_check/voice_check_screen.dart';
import '../screens/reports/reports_screen.dart';
import '../screens/appointments/appointments_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/vault/vault_screen.dart';
import '../screens/help/find_help_screen.dart';
import '../screens/analytics/analytics_dashboard_screen.dart';

class AppRouter {
  static final _rootNavigatorKey = GlobalKey<NavigatorState>();
  static final _shellNavigatorKey = GlobalKey<NavigatorState>();

  static GoRouter router(AppState appState) {
    return GoRouter(
      navigatorKey: _rootNavigatorKey,
      initialLocation: '/splash',
      routes: [
        GoRoute(
          path: '/splash',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/onboarding',
          builder: (context, state) => const OnboardingScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/signup',
          builder: (context, state) => const SignUpScreen(),
        ),
        GoRoute(
          path: '/account-success',
          builder: (context, state) => const AccountSuccessScreen(),
        ),
        GoRoute(
          path: '/emergency-contact-setup',
          builder: (context, state) => const EmergencyContactSetupScreen(),
        ),
        ShellRoute(
          navigatorKey: _shellNavigatorKey,
          builder: (context, state, child) => MainShell(child: child, state: state),
          routes: [
            GoRoute(
              path: '/home',
              pageBuilder: (context, state) => const NoTransitionPage(
                child: HomeScreen(),
              ),
            ),
            GoRoute(
              path: '/emergency',
              pageBuilder: (context, state) => const NoTransitionPage(
                child: EmergencyScreen(),
              ),
            ),
            GoRoute(
              path: '/reports',
              pageBuilder: (context, state) => const NoTransitionPage(
                child: ReportsScreen(),
              ),
            ),
            GoRoute(
              path: '/profile',
              pageBuilder: (context, state) => const NoTransitionPage(
                child: ProfileScreen(),
              ),
            ),
            GoRoute(
              path: '/vault',
              pageBuilder: (context, state) => const NoTransitionPage(
                child: VaultScreen(),
              ),
            ),
            GoRoute(
              path: '/find-help',
              pageBuilder: (context, state) => const NoTransitionPage(
                child: FindHelpScreen(),
              ),
            ),
            GoRoute(
              path: '/analytics',
              pageBuilder: (context, state) => const NoTransitionPage(
                child: AnalyticsDashboardScreen(),
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/symptoms',
          builder: (context, state) => const SymptomScreen(),
        ),
        GoRoute(
          path: '/medications',
          builder: (context, state) => const MedicationScreen(),
        ),
        GoRoute(
          path: '/peak-flow',
          builder: (context, state) => const PeakFlowScreen(),
        ),
        GoRoute(
          path: '/food-safety',
          builder: (context, state) => const FoodSafetyScreen(),
        ),
        GoRoute(
          path: '/voice-check',
          builder: (context, state) => const VoiceCheckScreen(),
        ),
        GoRoute(
          path: '/appointments',
          builder: (context, state) => const AppointmentsScreen(),
        ),
      ],
    );
  }
}
