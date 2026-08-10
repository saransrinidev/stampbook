import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/stamp_controller.dart';
import '../screens/home_screen.dart';
import '../screens/login_screen.dart';
import '../screens/recovery_setup_screen.dart';
import '../theme/palette.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    required this.authController,
    required this.stampController,
    required this.isDark,
    required this.onToggleTheme,
    required this.onLogout,
  });

  final AuthController authController;
  final StampController stampController;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: authController,
      builder: (context, _) {
        if (authController.isLoading) {
          return const _AuthSplash();
        }
        if (authController.isAuthenticated) {
          if (authController.pendingRecoverySetup) {
            return RecoverySetupScreen(
              authController: authController,
              isDark: isDark,
            );
          }
          return HomeScreen(
            controller: stampController,
            isDark: isDark,
            onToggleTheme: onToggleTheme,
            onLogout: onLogout,
            userId: authController.currentUser?.id,
            username: authController.currentUser?.username,
          );
        }
        return LoginScreen(
          authController: authController,
          isDark: isDark,
        );
      },
    );
  }
}

class _AuthSplash extends StatelessWidget {
  const _AuthSplash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Palette.bg,
      body: Center(child: CircularProgressIndicator(color: Palette.orange)),
    );
  }
}
