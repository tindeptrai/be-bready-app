import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/network/api_client.dart';
import 'core/network/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/mascot_loader.dart';
import 'core/theme/theme_controller.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'features/auth/login_screen.dart';
import 'features/home/home_shell.dart';
import 'features/onboarding/onboarding_screen.dart';

final _navigatorKey = GlobalKey<NavigatorState>();

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ApiClient.navigatorKey = _navigatorKey;
    final themeMode = ref.watch(themeModeProvider);
    final accent = ref.watch(accentProvider);
    return MaterialApp(
      title: 'Bready',
      theme: buildLightTheme(accent),
      darkTheme: buildDarkTheme(accent),
      themeMode: themeMode,
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      routes: {
        '/onboarding': (_) => const OnboardingScreen(),
        '/login': (_) => const LoginScreen(),
        '/home': (_) => const HomeShell(),
      },
      home: const _AuthGate(),
    );
  }
}

/// Kiểm tra token khi khởi động, route tới login hoặc home.
class _AuthGate extends StatefulWidget {
  const _AuthGate();
  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final loggedIn = await TokenStorage().hasToken();
    if (!mounted) return;
    if (loggedIn) {
      Navigator.pushReplacementNamed(context, '/home');
      return;
    }
    // Chưa đăng nhập: lần đầu → onboarding, các lần sau → login.
    final onboarded =
        Hive.box('settings').get('onboardingDone', defaultValue: false) as bool;
    Navigator.pushReplacementNamed(context, onboarded ? '/login' : '/onboarding');
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: const MascotLoader(),
    );
  }
}
