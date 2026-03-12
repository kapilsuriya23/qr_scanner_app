import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/auth_model.dart';

enum AuthResult {
  success,
  invalidCredentials,
  emailAlreadyExists,
  weakPassword,
  invalidEmail,
  userNotFound,
  unknownError,
}

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _usersKey = 'auth_users';
  static const _sessionKey = 'auth_session';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  SharedPreferences get _p {
    assert(_prefs != null, 'AuthService.init() must be called first');
    return _prefs!;
  }

  // ─── Session ───────────────────────────────────────────────────────────────

  /// Returns the currently logged-in user, or null if no session.
  Future<UserModel?> getCurrentUser() async {
    try {
      final raw = _p.getString(_sessionKey);
      if (raw == null) return null;
      return UserModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('AuthService.getCurrentUser error: $e');
      return null;
    }
  }

  /// Persists user session locally.
  Future<void> _saveSession(UserModel user) async {
    await _p.setString(_sessionKey, jsonEncode(user.toJson()));
  }

  /// Clears the local session.
  Future<void> clearSession() async {
    await _p.remove(_sessionKey);
  }

  // ─── Register ──────────────────────────────────────────────────────────────

  Future<({AuthResult result, UserModel? user})> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      if (!_isValidEmail(email)) {
        return (result: AuthResult.invalidEmail, user: null);
      }
      if (password.length < 6) {
        return (result: AuthResult.weakPassword, user: null);
      }

      final users = await _loadUsers();

      // Check duplicate email
      if (users.any((u) => u['email'] == email.toLowerCase())) {
        return (result: AuthResult.emailAlreadyExists, user: null);
      }

      final id = _generateId();
      final hashedPassword = _hashPassword(password);
      final now = DateTime.now();

      final newUserRecord = {
        'id': id,
        'email': email.toLowerCase(),
        'name': name.trim(),
        'passwordHash': hashedPassword,
        'createdAt': now.toIso8601String(),
      };

      users.add(newUserRecord);
      await _saveUsers(users);

      final user = UserModel(
        id: id,
        email: email.toLowerCase(),
        name: name.trim(),
        createdAt: now,
        lastLoginAt: now,
      );

      await _saveSession(user);
      return (result: AuthResult.success, user: user);
    } catch (e) {
      debugPrint('AuthService.register error: $e');
      return (result: AuthResult.unknownError, user: null);
    }
  }

  // ─── Login ─────────────────────────────────────────────────────────────────

  Future<({AuthResult result, UserModel? user})> login({
    required String email,
    required String password,
  }) async {
    try {
      if (!_isValidEmail(email)) {
        return (result: AuthResult.invalidEmail, user: null);
      }

      final users = await _loadUsers();
      final record = users.firstWhere(
        (u) => u['email'] == email.toLowerCase(),
        orElse: () => {},
      );

      if (record.isEmpty) {
        return (result: AuthResult.userNotFound, user: null);
      }

      final hashedPassword = _hashPassword(password);
      if (record['passwordHash'] != hashedPassword) {
        return (result: AuthResult.invalidCredentials, user: null);
      }

      final now = DateTime.now();
      final user = UserModel(
        id: record['id'] as String,
        email: record['email'] as String,
        name: record['name'] as String,
        createdAt: DateTime.parse(record['createdAt'] as String),
        lastLoginAt: now,
      );

      await _saveSession(user);
      return (result: AuthResult.success, user: user);
    } catch (e) {
      debugPrint('AuthService.login error: $e');
      return (result: AuthResult.unknownError, user: null);
    }
  }

  // ─── Forgot password (reset to new password) ──────────────────────────────

  Future<AuthResult> resetPassword({
    required String email,
    required String newPassword,
  }) async {
    try {
      if (!_isValidEmail(email)) return AuthResult.invalidEmail;
      if (newPassword.length < 6) return AuthResult.weakPassword;

      final users = await _loadUsers();
      final idx = users.indexWhere((u) => u['email'] == email.toLowerCase());

      if (idx == -1) return AuthResult.userNotFound;

      users[idx]['passwordHash'] = _hashPassword(newPassword);
      await _saveUsers(users);
      return AuthResult.success;
    } catch (e) {
      debugPrint('AuthService.resetPassword error: $e');
      return AuthResult.unknownError;
    }
  }

  // ─── Logout ────────────────────────────────────────────────────────────────

  Future<void> logout() async {
    await clearSession();
  }

  // ─── Private helpers ───────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> _loadUsers() async {
    try {
      final raw = _p.getString(_usersKey);
      if (raw == null) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveUsers(List<Map<String, dynamic>> users) async {
    await _p.setString(_usersKey, jsonEncode(users));
  }

  String _hashPassword(String password) {
    final bytes = utf8.encode(password + 'qr_scanner_salt_2025');
    return sha256.convert(bytes).toString();
  }

  String _generateId() {
    final rand = Random.secure();
    final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[\w\-.]+@[\w\-]+\.[a-zA-Z]{2,}$').hasMatch(email.trim());
  }
}
