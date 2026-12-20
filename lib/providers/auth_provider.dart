import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_model.dart';
import 'core_providers.dart';

class AuthState {
  final String? token;
  final UserProfile? user;
  final String? sessionMessage;

  const AuthState({
    this.token,
    this.user,
    this.sessionMessage,
  });

  bool get isAuthenticated => token != null && token!.isNotEmpty;

  const AuthState.unauthenticated({this.sessionMessage})
      : token = null,
        user = null;

  const AuthState.authenticated({
    required String this.token,
    required UserProfile this.user,
  }) : sessionMessage = null;
}

class AuthNotifier extends Notifier<AuthState> {
  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';

  @override
  AuthState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) {
      return const AuthState.unauthenticated();
    }

    var user = const UserProfile(
      name: 'Workspace User',
      email: 'user@stockmanager.app',
      role: 'Owner',
    );
    final rawUser = prefs.getString(_userKey);
    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawUser);
        if (decoded is Map) {
          user = UserProfile.fromJson(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {
        // Ignore malformed cached user JSON.
      }
    }

    return AuthState.authenticated(token: token, user: user);
  }

  Future<void> login(String email, String password) async {
    final api = ref.read(apiServiceProvider);
    final result = await api.login(email, password);
    await _persistSession(result.token, result.user);
  }

  Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final api = ref.read(apiServiceProvider);
    await api.register(
      username: username,
      email: email,
      password: password,
    );
  }

  Future<void> _persistSession(String token, UserProfile user) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
    ref.read(apiServiceProvider).setToken(token);
    state = AuthState.authenticated(token: token, user: user);
  }

  Future<void> updateProfile({
    required String name,
    String? avatarPath,
  }) async {
    final current = state;
    if (!current.isAuthenticated || current.user == null) return;
    final updatedUser = current.user!.copyWith(
      name: name.trim(),
      avatarPath: avatarPath,
    );
    await _persistSession(current.token!, updatedUser);
  }

  Future<void> logout() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    ref.read(apiServiceProvider).setToken(null);
    state = const AuthState.unauthenticated();
  }

  Future<void> handleUnauthorized() async {
    if (!state.isAuthenticated) return;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    ref.read(apiServiceProvider).setToken(null);
    state = const AuthState.unauthenticated(
      sessionMessage: 'Session expired. Please sign in again.',
    );
  }

  void clearSessionMessage() {
    if (state.sessionMessage != null && !state.isAuthenticated) {
      state = const AuthState.unauthenticated();
    }
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
