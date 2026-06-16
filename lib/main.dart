import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/intro_screen.dart';
import 'screens/home_screen.dart';
import 'screens/admin_screen.dart';
import 'screens/owner_screen.dart';
import 'services/auth_service.dart';
import 'services/demo_mode_service.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String? startupError;

  try {
    if (!kIsWeb) {
      await SystemChrome.setPreferredOrientations(
          [DeviceOrientation.portraitUp]);
    }

    final webAppId = DefaultFirebaseOptions.web.appId;
    final hasPlaceholderWebConfig =
        kIsWeb && webAppId.contains('your-web-app-id');

    if (hasPlaceholderWebConfig) {
      await DemoModeService.enable(
        reason:
            'Firebase web configuration is incomplete. Running local demo mode instead.',
      );
    } else {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (error) {
    startupError = 'App startup failed: $error';
  }

  runApp(PotholeGuardApp(startupError: startupError));
}

class PotholeGuardApp extends StatelessWidget {
  const PotholeGuardApp({super.key, this.startupError});

  final String? startupError;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pothole Guard AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF53B7FF),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF06101D),
        fontFamily: 'Roboto',
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
        ),
      ),
      home: startupError != null
          ? _StartupErrorScreen(message: startupError!)
          : DemoModeService.isEnabled
              ? ValueListenableBuilder<String?>(
                  valueListenable: DemoModeService.roleNotifier,
                  builder: (context, role, _) {
                    if (role == null) {
                      return const IntroScreen();
                    }
                    return _homeForRole(role);
                  },
                )
              : StreamBuilder<User?>(
                  stream: FirebaseAuth.instance.authStateChanges(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const _SplashScreen();
                    }
                    if (snapshot.hasData) {
                      return const _RoleRouter();
                    }
                    return const IntroScreen();
                  },
                ),
    );
  }

  Widget _homeForRole(String role) {
    switch (role) {
      case 'owner':
        return const OwnerHome();
      case 'admin':
        return const AdminHome();
      default:
        return const UserHome();
    }
  }
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050D1A),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF071428),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFF1A3A6E)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFFFB347),
                        size: 28,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Startup Problem',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    message,
                    style: const TextStyle(
                      color: Color(0xFFA6B6C8),
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Current web config uses a placeholder Firebase app ID, so Chrome cannot finish initializing Firebase yet.',
                    style: TextStyle(
                      color: Color(0xFF8899AA),
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF050D1A),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.radar_rounded, color: Color(0xFF4A9EFF), size: 64),
            SizedBox(height: 16),
            Text('POTHOLE GUARD AI',
                style: TextStyle(
                    color: Color(0xFF4A9EFF),
                    fontSize: 20,
                    letterSpacing: 4,
                    fontWeight: FontWeight.bold)),
            SizedBox(height: 24),
            CircularProgressIndicator(
                color: Color(0xFF4A9EFF), strokeWidth: 1.5),
          ],
        ),
      ),
    );
  }
}

class _RoleRouter extends StatefulWidget {
  const _RoleRouter();

  @override
  State<_RoleRouter> createState() => _RoleRouterState();
}

class _RoleRouterState extends State<_RoleRouter> {
  @override
  void initState() {
    super.initState();
    _route();
  }

  Future<void> _route() async {
    final role = await AuthService().getCurrentUserRole();
    if (!mounted) return;
    Widget home;
    switch (role) {
      case 'owner':
        home = const OwnerHome();
        break;
      case 'admin':
        home = const AdminHome();
        break;
      default:
        home = const UserHome();
    }
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => home));
  }

  @override
  Widget build(BuildContext context) => const _SplashScreen();
}
