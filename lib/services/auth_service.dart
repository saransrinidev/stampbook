import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../models/app_user.dart';

class AuthService {
  AuthService({sb.SupabaseClient? client})
      : _client = client ?? sb.Supabase.instance.client;

  static const _keyPendingRecovery = 'session.pending_recovery';
  static const _syntheticDomain = 'stampbook.app';

  final sb.SupabaseClient _client;

  /// Maps a username to the synthetic email used by Supabase Auth.
  /// Usernames are lowercased and stripped of characters that are invalid in an
  /// email local-part so every username maps to a stable address.
  static String authEmailFor(String username) {
    var local = username
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9._-]'), '.');
    while (local.contains('..')) {
      local = local.replaceAll('..', '.');
    }
    local = local.replaceAll(RegExp(r'^\.+|\.+$'), '');
    if (local.isEmpty) local = 'user';
    return '$local@$_syntheticDomain';
  }

  AppUser? get currentUser {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return _userFromAuth(user);
  }

  /// Makes sure a profile row exists for the signed-in user. Safe to call
  /// anytime; does nothing when logged out or when the row already exists.
  Future<void> ensureUserProfile() async {
    if (_client.auth.currentUser == null) return;
    try {
      await _client.rpc('ensure_user_profile');
    } catch (_) {
      // Best effort; the trigger normally covers signups.
    }
  }

  /// The signed-in Supabase user id, or null when logged out.
  String? get currentUserId => _client.auth.currentUser?.id;

  Future<bool> get hasPendingRecoverySetup async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyPendingRecovery) ?? false;
  }

  Future<void> setPendingRecoverySetup(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyPendingRecovery, value);
  }

  Future<SignUpResult> signUp({
    required String username,
    required String password,
  }) async {
    final normalized = username.trim();
    if (normalized.isEmpty) {
      throw const AuthException('Username cannot be empty.');
    }
    if (password.length < 6) {
      throw const AuthException('Password must be at least 6 characters.');
    }

    try {
      await _client.auth.signUp(
        email: authEmailFor(normalized),
        password: password,
        data: {'username': normalized},
      );
    } on sb.AuthException catch (error) {
      throw AuthException(_friendlyMessage(error.message));
    } on sb.PostgrestException catch (error) {
      throw AuthException(_friendlyMessage(error.message));
    }

    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException(
        'Email confirmation is enabled. Disable it in Supabase Auth '
        'settings (Sign In / Up -> Email -> Confirm email).',
      );
    }
    final recoveryCode = await _createRecoveryCode();
    return SignUpResult(user: _userFromAuth(user), recoveryCode: recoveryCode);
  }

  Future<AppUser> signInWithUsername({
    required String username,
    required String password,
  }) async {
    final normalized = username.trim();
    try {
      await _client.rpc('check_login_rate_limit', params: {
        'p_username': normalized,
      });
    } on sb.PostgrestException catch (error) {
      throw AuthException(_friendlyMessage(error.message));
    }

    try {
      await _client.auth.signInWithPassword(
        email: authEmailFor(normalized),
        password: password,
      );
    } on sb.AuthException catch (error) {
      await _recordLoginFailure(normalized);
      throw AuthException(_friendlyMessage(error.message));
    } on sb.PostgrestException catch (error) {
      await _recordLoginFailure(normalized);
      throw AuthException(_friendlyMessage(error.message));
    }

    await _clearLoginFailures(normalized);
    return _userFromAuth(_client.auth.currentUser!);
  }

  Future<void> _recordLoginFailure(String username) async {
    try {
      await _client.rpc('record_login_failure', params: {
        'p_username': username,
      });
    } catch (_) {
      // Best effort; rate limiting is a defense, not a blocker.
    }
  }

  Future<void> _clearLoginFailures(String username) async {
    try {
      await _client.rpc('clear_login_failures', params: {
        'p_username': username,
      });
    } catch (_) {
      // Best effort.
    }
  }

  Future<void> setRecoveryDetails({
    required String question,
    required String answer,
  }) async {
    try {
      await _client.rpc('set_recovery_details', params: {
        'p_question': question.trim(),
        'p_answer': answer.trim(),
      });
    } on sb.PostgrestException catch (error) {
      throw AuthException(_friendlyMessage(error.message));
    }
  }

  Future<String> getSecurityQuestion(String username) async {
    try {
      final data = await _client.rpc('get_security_question', params: {
        'p_username': username.trim(),
      });
      return data?.toString() ?? '';
    } on sb.PostgrestException catch (error) {
      throw AuthException(_friendlyMessage(error.message));
    }
  }

  Future<void> resetPasswordWithCode({
    required String username,
    required String code,
    required String newPassword,
  }) async {
    try {
      await _client.rpc('reset_password_with_code', params: {
        'p_username': username.trim(),
        'p_code': code.trim(),
        'p_new_password': newPassword,
      });
    } on sb.PostgrestException catch (error) {
      throw AuthException(_friendlyMessage(error.message));
    }
  }

  Future<void> resetPasswordWithAnswer({
    required String username,
    required String answer,
    required String newPassword,
  }) async {
    try {
      await _client.rpc('reset_password_with_answer', params: {
        'p_username': username.trim(),
        'p_answer': answer.trim(),
        'p_new_password': newPassword,
      });
    } on sb.PostgrestException catch (error) {
      throw AuthException(_friendlyMessage(error.message));
    }
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyPendingRecovery);
  }

  Future<String> _createRecoveryCode() async {
    try {
      final data = await _client.rpc('create_recovery_code');
      return data?.toString() ?? '';
    } on sb.PostgrestException catch (error) {
      throw AuthException(_friendlyMessage(error.message));
    }
  }

  AppUser _userFromAuth(sb.User user) => AppUser(
        id: user.id,
        username: (user.userMetadata?['username'] ?? '').toString(),
      );

  String _friendlyMessage(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('already taken') ||
        lower.contains('already registered') ||
        lower.contains('already exists')) {
      return 'That username is already taken.';
    }
    if (lower.contains('invalid login') ||
        lower.contains('invalid credentials') ||
        lower.contains('wrong password')) {
      return 'Invalid username or password.';
    }
    if (lower.contains('invalid recovery code')) {
      return 'Invalid recovery code.';
    }
    if (lower.contains('incorrect security answer')) {
      return 'Incorrect security answer.';
    }
    if (lower.contains('no security question')) {
      return 'No security question found for that username.';
    }
    if (lower.contains('no user found')) {
      return 'No user found with that username.';
    }
    if (lower.contains('too many attempts')) {
      return 'Too many attempts. Please try again later.';
    }
    if (lower.contains('already friends')) {
      return 'You are already friends with this user.';
    }
    if (lower.contains('no user found with that username')) {
      return 'No user found with that username.';
    }
    return message;
  }
}

class SignUpResult {
  const SignUpResult({required this.user, this.recoveryCode});

  final AppUser user;
  final String? recoveryCode;
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
