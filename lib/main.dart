import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'providers/app_state.dart';
import 'router/app_router.dart';
import 'utils/app_theme.dart';
import 'services/aqi_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase (will gracefully handle if not configured)
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase init: $e (Google Sign-In may not work without firebase config)');
  }

  final appState = AppState();
  await appState.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appState),
        ChangeNotifierProvider.value(value: AqiService.instance),
      ],
      child: AsthmaCareApp(appState: appState),
    ),
  );
}

class AsthmaCareApp extends StatefulWidget {
  final AppState appState;
  const AsthmaCareApp({super.key, required this.appState});

  @override
  State<AsthmaCareApp> createState() => _AsthmaCareAppState();
}

class _AsthmaCareAppState extends State<AsthmaCareApp> {
  late final _router = AppRouter.router(widget.appState);

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'AsthmaCare',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: _router,
    );
  }
}
