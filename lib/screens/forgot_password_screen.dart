import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/auth_controller.dart';
import '../theme/palette.dart';

enum _ResetMethod { code, question }

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    required this.authController,
    required this.isDark,
  });

  final AuthController authController;
  final bool isDark;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _secretController = TextEditingController();
  final _newPasswordController = TextEditingController();
  _ResetMethod _method = _ResetMethod.code;
  String? _username;
  String? _question;
  bool _loadingQuestion = false;
  bool _submitting = false;

  bool get _stepUsername => _username == null;

  bool get isDark => widget.isDark;

  Color get bg => isDark ? Palette.bg : Palette.lightBg;
  Color get fg => isDark ? Palette.white : Palette.darkText;
  Color get muted => isDark ? Palette.muted : Palette.lightMuted;
  Color get cardBg => isDark ? Palette.surface : Palette.lightSurface;
  Color get border => isDark ? Palette.subtle : Palette.lightBorder;

  @override
  void dispose() {
    _usernameController.dispose();
    _secretController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  Future<void> _continueWithUsername() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _username = _usernameController.text.trim());
  }

  Future<void> _loadQuestion() async {
    final username = _username;
    if (username == null) return;
    setState(() => _loadingQuestion = true);
    try {
      final question =
          await widget.authController.getSecurityQuestion(username);
      if (!mounted) return;
      setState(() => _question = question);
    } catch (error) {
      if (!mounted) return;
      setState(() => _question = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: cardBg,
          content: Text(
            error.toString(),
            style: const TextStyle(color: Palette.orange),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _loadingQuestion = false);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_method == _ResetMethod.code &&
        _secretController.text.trim().length != 12) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: cardBg,
          content: const Text(
            'Enter the full 12-character code.',
            style: TextStyle(color: Palette.orange),
          ),
        ),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      final username = _username!;
      final newPassword = _newPasswordController.text;
      if (_method == _ResetMethod.code) {
        await widget.authController.resetPasswordWithCode(
          username: username,
          code: _secretController.text.trim(),
          newPassword: newPassword,
        );
      } else {
        await widget.authController.resetPasswordWithAnswer(
          username: username,
          answer: _secretController.text.trim(),
          newPassword: newPassword,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: cardBg,
          content: const Text(
            'Password reset. Sign in with your new password.',
            style: TextStyle(color: Palette.orange),
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: cardBg,
          content: Text(
            error.toString(),
            style: const TextStyle(color: Palette.orange),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: fg,
        title: const Text(
          'RESET PASSWORD',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 2),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          child: Form(
            key: _formKey,
            child: AnimatedBuilder(
              animation: widget.authController,
              builder: (context, _) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_stepUsername) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Enter your username to recover your account.',
                        style: TextStyle(color: muted, fontSize: 13, height: 1.5),
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _usernameController,
                        enabled: !_submitting,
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
                        validator: (value) =>
                            (value?.trim().isEmpty ?? true)
                                ? 'Enter your username'
                                : null,
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _submitting ? null : _continueWithUsername,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Palette.orange,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: border,
                            shape: const StadiumBorder(),
                          ),
                          child: const Text(
                            'CONTINUE',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 8),
                      Text(
                        'Resetting for @${_username}',
                        style: TextStyle(
                          color: fg,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _submitting
                            ? null
                            : () => setState(() {
                                  _username = null;
                                  _usernameController.clear();
                                  _question = null;
                                  _secretController.clear();
                                }),
                        child: Text(
                          'NOT YOUR ACCOUNT? CHANGE USERNAME',
                          style: TextStyle(
                            color: Palette.orange,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SegmentedButton<_ResetMethod>(
                        segments: const [
                          ButtonSegment(
                            value: _ResetMethod.code,
                            label: Text('SECRET CODE'),
                            icon: Icon(Icons.key_outlined, size: 16),
                          ),
                          ButtonSegment(
                            value: _ResetMethod.question,
                            label: Text('SECURITY QUESTION'),
                            icon: Icon(Icons.help_outline, size: 16),
                          ),
                        ],
                        selected: {_method},
                        onSelectionChanged: _submitting
                            ? null
                            : (selection) {
                                setState(() {
                                  _method = selection.first;
                                  _secretController.clear();
                                  _question = null;
                                });
                                if (_method == _ResetMethod.question) {
                                  _loadQuestion();
                                }
                              },
                        style: ButtonStyle(
                          backgroundColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                                ? Palette.orange
                                : cardBg,
                          ),
                          foregroundColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                                ? Colors.white
                                : muted,
                          ),
                          side: WidgetStatePropertyAll(BorderSide(color: border)),
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (_method == _ResetMethod.question) ...[
                        Text(
                          'Your security question:',
                          style: TextStyle(color: muted, fontSize: 12, height: 1.4),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: border),
                          ),
                          child: _loadingQuestion
                              ? const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(6),
                                    child: SizedBox.square(
                                      dimension: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Palette.orange,
                                      ),
                                    ),
                                  ),
                                )
                              : Text(
                                  _question ?? 'No question loaded yet.',
                                  style: TextStyle(
                                    color: fg,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    height: 1.4,
                                  ),
                                ),
                        ),
                        if (_question == null && !_loadingQuestion) ...[
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: _submitting ? null : _loadQuestion,
                            icon: const Icon(Icons.refresh, size: 16),
                            label: const Text(
                              'LOAD QUESTION',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: Palette.orange,
                            ),
                          ),
                        ],
                      ],
                      const SizedBox(height: 20),
                      if (_method == _ResetMethod.code)
                        _CodeBoxesField(
                          controller: _secretController,
                          enabled: !_submitting,
                          foreground: fg,
                          border: border,
                          cardBg: cardBg,
                        )
                      else
                        TextFormField(
                          controller: _secretController,
                          enabled: !_submitting,
                          obscureText: true,
                          textCapitalization: TextCapitalization.none,
                          autocorrect: false,
                          style: TextStyle(color: fg),
                          decoration: InputDecoration(
                            labelText: 'YOUR ANSWER',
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
                          validator: (value) =>
                              (value?.trim().isEmpty ?? true)
                                  ? 'Enter your answer'
                                  : null,
                        ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _newPasswordController,
                        enabled: !_submitting,
                        obscureText: true,
                        style: TextStyle(color: fg),
                        decoration: InputDecoration(
                          labelText: 'NEW PASSWORD',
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
                          final v = value ?? '';
                          if (v.isEmpty) return 'Enter a new password';
                          if (v.length < 6) {
                            return 'Password must be at least 6 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _submitting ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Palette.orange,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: border,
                            shape: const StadiumBorder(),
                          ),
                          child: _submitting
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'RESET PASSWORD',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 2,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _CodeBoxesField extends StatefulWidget {
  const _CodeBoxesField({
    required this.controller,
    required this.enabled,
    required this.foreground,
    required this.border,
    required this.cardBg,
  });

  final TextEditingController controller;
  final bool enabled;
  final Color foreground;
  final Color border;
  final Color cardBg;

  @override
  State<_CodeBoxesField> createState() => _CodeBoxesFieldState();
}

class _CodeBoxesFieldState extends State<_CodeBoxesField> {
  static const int _length = 12;

  final List<TextEditingController> _boxes = List.generate(
    _length,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _nodes = List.generate(_length, (_) => FocusNode());

  @override
  void dispose() {
    for (final box in _boxes) {
      box.dispose();
    }
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _sync() {
    final value = _boxes.map((box) => box.text).join();
    if (widget.controller.text != value) {
      widget.controller.text = value;
    }
  }

  void _handleChanged(int index, String value) {
    if (value.length > 1) {
      final chars = value.characters.toList();
      var offset = index;
      for (final ch in chars) {
        if (offset >= _length) break;
        _boxes[offset].text = ch;
        offset++;
      }
      _sync();
      if (offset < _length) {
        _nodes[offset].requestFocus();
      } else {
        FocusScope.of(context).unfocus();
      }
      return;
    }

    if (value.isEmpty) {
      _sync();
      if (index > 0) {
        _nodes[index - 1].requestFocus();
      }
      return;
    }

    _boxes[index].text = value;
    _sync();
    if (index < _length - 1) {
      _nodes[index + 1].requestFocus();
    } else {
      FocusScope.of(context).unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var group = 0; group < 3; group++) ...[
          if (group > 0) const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                _box(group * 4 + i),
              ],
            ],
          ),
        ],
        const SizedBox(height: 10),
        Text(
          'ENTER THE 12-CHARACTER CODE',
          style: TextStyle(
            color: widget.foreground.withValues(alpha: 0.5),
            fontSize: 9,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _box(int index) {
    return SizedBox(
      width: 44,
      height: 50,
      child: TextField(
        controller: _boxes[index],
        focusNode: _nodes[index],
        enabled: widget.enabled,
        textAlign: TextAlign.center,
        maxLength: 12,
        autocorrect: false,
        textCapitalization: TextCapitalization.characters,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
        ],
        style: TextStyle(
          color: widget.foreground,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: widget.cardBg,
          contentPadding: EdgeInsets.zero,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: widget.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Palette.orange, width: 1.5),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: widget.border),
          ),
        ),
        onChanged: (value) => _handleChanged(index, value),
      ),
    );
  }
}
