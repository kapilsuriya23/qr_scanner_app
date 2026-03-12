import 'package:flutter/foundation.dart';
import '../models/auth_model.dart';
import '../services/auth_service.dart';

enum AuthState { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService.instance;

  AuthState _authState = AuthState.unknown;
  UserModel? _user;
  String? _errorMessage;
  bool _isLoading = false;

  // ─── Getters ───────────────────────────────────────────────────────────────

  AuthState get authState => _authState;
  UserModel? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _authState == AuthState.authenticated;

  // ─── Initialisation ────────────────────────────────────────────────────────

  Future<void> initialise() async {
    await _authService.init();
    final savedUser = await _authService.getCurrentUser();
    if (savedUser != null) {
      _user = savedUser;
      _authState = AuthState.authenticated;
    } else {
      _authState = AuthState.unauthenticated;
    }
    notifyListeners();
  }

  // ─── Register ──────────────────────────────────────────────────────────────

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _clearError();

    final result = await _authService.register(
      name: name,
      email: email,
      password: password,
    );

    _setLoading(false);

    if (result.result == AuthResult.success && result.user != null) {
      _user = result.user;
      _authState = AuthState.authenticated;
      notifyListeners();
      return true;
    }

    _errorMessage = _messageFor(result.result);
    notifyListeners();
    return false;
  }

  // ─── Login ─────────────────────────────────────────────────────────────────

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _clearError();

    final result = await _authService.login(email: email, password: password);

    _setLoading(false);

    if (result.result == AuthResult.success && result.user != null) {
      _user = result.user;
      _authState = AuthState.authenticated;
      notifyListeners();
      return true;
    }

    _errorMessage = _messageFor(result.result);
    notifyListeners();
    return false;
  }

  // ─── Reset password ────────────────────────────────────────────────────────

  Future<bool> resetPassword({
    required String email,
    required String newPassword,
  }) async {
    _setLoading(true);
    _clearError();

    final result = await _authService.resetPassword(
      email: email,
      newPassword: newPassword,
    );

    _setLoading(false);

    if (result == AuthResult.success) return true;

    _errorMessage = _messageFor(result);
    notifyListeners();
    return false;
  }

  // ─── Logout ────────────────────────────────────────────────────────────────

  Future<void> logout() async {
    await _authService.logout();
    _user = null;
    _authState = AuthState.unauthenticated;
    _clearError();
    notifyListeners();
  }

  void clearError() => _clearError();

  // ─── Private helpers ───────────────────────────────────────────────────────

  void _setLoading(bool val) {
    _isLoading = val;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  String _messageFor(AuthResult result) {
    switch (result) {
      case AuthResult.invalidEmail:
        return 'Please enter a valid email address.';
      case AuthResult.weakPassword:
        return 'Password must be at least 6 characters.';
      case AuthResult.emailAlreadyExists:
        return 'An account with this email already exists.';
      case AuthResult.invalidCredentials:
        return 'Incorrect password. Please try again.';
      case AuthResult.userNotFound:
        return 'No account found with this email.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
