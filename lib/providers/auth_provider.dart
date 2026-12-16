import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthProvider extends ChangeNotifier {
  bool _isLoggedIn = false;
  StreamSubscription<AuthState>? _subscription;

  bool get isLoggedIn => _isLoggedIn;

  SupabaseClient get _client => Supabase.instance.client;

  AuthProvider() {
    checkLoginStatus();
    _subscription = _client.auth.onAuthStateChange.listen((_) {
      checkLoginStatus();
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void checkLoginStatus() {
    final loggedIn = _client.auth.currentSession != null;
    if (loggedIn == _isLoggedIn) return;
    _isLoggedIn = loggedIn;
    notifyListeners();
  }

  Future<void> login({required String email, required String password}) async {
    await _client.auth.signInWithPassword(email: email, password: password);
    await _ensureProfile();
    checkLoginStatus();
  }

  /// Registers a new reader. Returns true when the user is signed in right
  /// away, or false when they must confirm their email first.
  Future<bool> register({
    required String email,
    required String password,
    required String username,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      // Kept so the profile can still be created after email confirmation.
      data: {'username': username},
    );

    if (response.session == null) return false;

    await _ensureProfile(username: username);
    checkLoginStatus();
    return true;
  }

  /// Makes sure a `profiles` row exists for the signed-in user. With email
  /// confirmation on, there is no session at sign-up time, so the row is
  /// created on first login instead.
  Future<void> _ensureProfile({String? username}) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    try {
      final existing = await _client
          .from('profiles')
          .select('id')
          .eq('id', user.id)
          .maybeSingle();
      if (existing != null) return;

      final name =
          username ??
          (user.userMetadata?['username'] as String?) ??
          (user.email?.split('@').first ?? 'reader');
      await _client.from('profiles').insert({'id': user.id, 'username': name});
    } catch (e) {
      debugPrint('Could not ensure profile: $e');
    }
  }

  Future<void> sendPasswordReset(String email) async {
    await _client.auth.resetPasswordForEmail(email);
  }

  Future<void> logout() async {
    await _client.auth.signOut();
    checkLoginStatus();
  }

  /// Turns a raw backend exception into something a reader can act on.
  static String friendlyError(Object error) {
    if (error is AuthException) {
      final message = error.message.toLowerCase();
      if (message.contains('invalid login')) {
        return 'Wrong email or password.';
      }
      if (message.contains('already registered')) {
        return 'An account with that email already exists.';
      }
      if (message.contains('email not confirmed')) {
        return 'Please confirm your email first, then sign in.';
      }
      if (message.contains('password')) {
        return error.message;
      }
      return error.message;
    }
    return 'Something went wrong. Check your connection and try again.';
  }
}
