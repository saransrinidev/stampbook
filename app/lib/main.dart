import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'controllers/auth_controller.dart';
import 'controllers/stamp_controller.dart';
import 'theme/palette.dart';
import 'widgets/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(isOptional: true);
  final supabaseUrl = dotenv.env['SUPABASE_URL'];
  final supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY'];
  if (supabaseUrl == null ||
      supabaseUrl.isEmpty ||
      supabaseUrl.contains('your-project') ||
      supabaseAnonKey == null ||
      supabaseAnonKey.isEmpty) {
    throw StateError(
      'Missing SUPABASE_URL or SUPABASE_ANON_KEY in .env (see .env.example).',
    );
  }

  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabaseAnonKey,
  );

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Palette.bg,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const StampBookApp());
}

class StampBookApp extends StatefulWidget {
  const StampBookApp({super.key});

  @override
  State<StampBookApp> createState() => _StampBookAppState();
}

class _StampBookAppState extends State<StampBookApp> {
  final StampController _stamps = StampController();
  final AuthController _auth = AuthController();
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  ThemeMode _themeMode = ThemeMode.dark;

  bool get isDark => _themeMode == ThemeMode.dark;

  void _toggleTheme() {
    setState(() => _themeMode = isDark ? ThemeMode.light : ThemeMode.dark);
    final dark = _themeMode == ThemeMode.dark;
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: dark ? Palette.bg : Palette.lightBg,
      systemNavigationBarIconBrightness:
          dark ? Brightness.light : Brightness.dark,
    ));
  }

  Future<void> _logout() async {
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    await _stamps.clearCache();
    await _auth.signOut();
  }

  @override
  void dispose() {
    _auth.dispose();
    _stamps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'StampBook',
        debugShowCheckedModeBanner: false,
        themeMode: _themeMode,
        theme: ThemeData(
          brightness: Brightness.light,
          scaffoldBackgroundColor: Palette.lightBg,
          colorScheme: const ColorScheme.light(
            primary: Palette.orange,
            onPrimary: Colors.white,
            secondary: Palette.peach,
            surface: Palette.lightSurface,
            onSurface: Palette.darkText,
            outline: Palette.lightBorder,
          ),
          useMaterial3: true,
        ),
        darkTheme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: Palette.bg,
          colorScheme: const ColorScheme.dark(
            primary: Palette.orange,
            onPrimary: Colors.white,
            secondary: Palette.peach,
            surface: Palette.bg,
            onSurface: Palette.white,
            outline: Palette.subtle,
          ),
          useMaterial3: true,
        ),
        home: AuthGate(
          authController: _auth,
          stampController: _stamps,
          isDark: isDark,
          onToggleTheme: _toggleTheme,
          onLogout: _logout,
        ),
        navigatorKey: _navigatorKey,
      );
}
