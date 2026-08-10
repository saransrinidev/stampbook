import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../theme/palette.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.authController,
    required this.isDark,
  });

  final AuthController authController;
  final bool isDark;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignUp = false;
  bool _obscurePassword = true;

  bool get isDark => widget.isDark;

  Color get bg => isDark ? Palette.bg : Palette.lightBg;
  Color get fg => isDark ? Palette.white : Palette.darkText;
  Color get muted => isDark ? Palette.muted : Palette.lightMuted;
  Color get border => isDark ? Palette.subtle : Palette.lightBorder;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final username = _usernameController.text;
    final password = _passwordController.text;
    try {
      if (_isSignUp) {
        await widget.authController.signUp(
          username: username,
          password: password,
        );
      } else {
        await widget.authController.signIn(
          username: username,
          password: password,
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: isDark ? Palette.surface : Palette.lightSurface,
          content: Text(
            error.toString(),
            style: const TextStyle(color: Palette.orange),
          ),
        ),
      );
    }
  }

  void _toggleMode() {
    setState(() => _isSignUp = !_isSignUp);
    _formKey.currentState?.reset();
  }

  void _forgotPassword() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ForgotPasswordScreen(
          authController: widget.authController,
          isDark: widget.isDark,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: widget.authController,
          builder: (context, _) {
            final authenticating = widget.authController.isAuthenticating;
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 48),
                  const _BrandMark(),
                  const SizedBox(height: 20),
                  Text(
                    'STAMPBOOK',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: fg,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'DIGITAL PASSPORT',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Palette.orange,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Sign in to sync your travel passport across devices.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 40),
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _usernameController,
                          enabled: !authenticating,
                          textCapitalization: TextCapitalization.none,
                          autocorrect: false,
                          style: TextStyle(color: fg),
                          decoration: InputDecoration(
                            labelText: 'USERNAME',
                            labelStyle: TextStyle(
                              color: muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                            enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: border),
                            ),
                            focusedBorder: const UnderlineInputBorder(
                              borderSide: BorderSide(color: Palette.orange),
                            ),
                          ),
                          validator: (value) {
                            final v = value?.trim() ?? '';
                            if (v.isEmpty) return 'Enter a username';
                            if (v.length < 3) {
                              return 'Username must be at least 3 characters';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _passwordController,
                          enabled: !authenticating,
                          obscureText: _obscurePassword,
                          style: TextStyle(color: fg),
                          decoration: InputDecoration(
                            labelText: 'PASSWORD',
                            labelStyle: TextStyle(
                              color: muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                            enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: border),
                            ),
                            focusedBorder: const UnderlineInputBorder(
                              borderSide: BorderSide(color: Palette.orange),
                            ),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: muted,
                                size: 20,
                              ),
                            ),
                          ),
                          validator: (value) {
                            final v = value ?? '';
                            if (v.isEmpty) return 'Enter a password';
                            if (_isSignUp && v.length < 6) {
                              return 'Password must be at least 6 characters';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 32),
                        SizedBox(
                          height: 56,
                          child: ElevatedButton(
                            onPressed: authenticating ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Palette.orange,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: border,
                              shape: const StadiumBorder(),
                            ),
                            child: authenticating
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    _isSignUp ? 'SIGN UP' : 'SIGN IN',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 2,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: authenticating ? null : _toggleMode,
                          child: Text(
                            _isSignUp
                                ? 'ALREADY HAVE AN ACCOUNT? SIGN IN'
                                : "DON'T HAVE AN ACCOUNT? SIGN UP",
                            style: TextStyle(
                              color: muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        if (!_isSignUp) ...[
                          const SizedBox(height: 4),
                          TextButton(
                            onPressed: authenticating ? null : _forgotPassword,
                            child: Text(
                              'FORGOT PASSWORD?',
                              style: TextStyle(
                                color: Palette.orange,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(width: 36, height: 1, color: border),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'COLLECT EXPERIENCES\nNOT JUST PLACES',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: muted,
                            fontSize: 7,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.8,
                            height: 1.6,
                          ),
                        ),
                      ),
                      Container(width: 36, height: 1, color: border),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _dot(Palette.orange),
        const SizedBox(width: 7),
        _dot(Palette.peach),
        const SizedBox(width: 7),
        _dot(Palette.silver),
      ],
    );
  }

  Widget _dot(Color color) => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}
