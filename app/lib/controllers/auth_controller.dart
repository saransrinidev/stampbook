import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';

class AuthController extends ChangeNotifier {
  AuthController({AuthService? authService})
      : _authService = authService ?? AuthService() {
    _restoreSession();
  }

  final AuthService _authService;

  AppUser? _currentUser;
  bool _isLoading = true;
  bool _isAuthenticating = false;
  bool _pendingRecoverySetup = false;
  String? _recoveryCode;

  AppUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;
  bool get isAuthenticating => _isAuthenticating;
  bool get pendingRecoverySetup => _pendingRecoverySetup;
  String? get recoveryCode => _recoveryCode;

  Future<void> _restoreSession() async {
    _currentUser = _authService.currentUser;
    if (_currentUser != null) {
      await _authService.ensureUserProfile();
    }
    _pendingRecoverySetup = await _authService.hasPendingRecoverySetup;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> signUp({required String username, required String password}) async {
    if (_isAuthenticating) return;
    _isAuthenticating = true;
    notifyListeners();
    try {
      final result = await _authService.signUp(
        username: username,
        password: password,
      );
      await _authService.ensureUserProfile();
      _currentUser = result.user;
      _recoveryCode = result.recoveryCode;
      _pendingRecoverySetup = true;
      await _authService.setPendingRecoverySetup(true);
    } finally {
      _isAuthenticating = false;
      notifyListeners();
    }
  }

  Future<void> finishRecoverySetup({
    required String question,
    required String answer,
  }) async {
    if (_currentUser == null) return;
    try {
      await _authService.setRecoveryDetails(
        question: question,
        answer: answer,
      );
      _pendingRecoverySetup = false;
      await _authService.setPendingRecoverySetup(false);
      notifyListeners();
    } on AuthException {
      rethrow;
    }
  }

  Future<void> signIn({required String username, required String password}) async {
    if (_isAuthenticating) return;
    _isAuthenticating = true;
    notifyListeners();
    try {
      _currentUser = await _authService.signInWithUsername(
        username: username,
        password: password,
      );
      await _authService.ensureUserProfile();
    } finally {
      _isAuthenticating = false;
      notifyListeners();
    }
  }

  Future<String> getSecurityQuestion(String username) =>
      _authService.getSecurityQuestion(username);

  Future<void> resetPasswordWithCode({
    required String username,
    required String code,
    required String newPassword,
  }) =>
      _authService.resetPasswordWithCode(
        username: username,
        code: code,
        newPassword: newPassword,
      );

  Future<void> resetPasswordWithAnswer({
    required String username,
    required String answer,
    required String newPassword,
  }) =>
      _authService.resetPasswordWithAnswer(
        username: username,
        answer: answer,
        newPassword: newPassword,
      );

  Future<void> signOut() async {
    await _authService.signOut();
    _currentUser = null;
    _recoveryCode = null;
    _pendingRecoverySetup = false;
    notifyListeners();
  }
}
