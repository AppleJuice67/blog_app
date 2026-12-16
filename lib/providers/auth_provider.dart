import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Tracks the signed-in session and whether that session belongs to the
/// site's author.
///
/// Authorship is decided by the database (the `is_owner()` function), never
/// by an ID or email stored in the app. Hiding controls here is only for
/// convenience: Row Level Security is what actually blocks visitors.
class AuthProvider extends ChangeNotifier {
  bool _isLoggedIn = false;
  bool _isOwner = false;
  bool _isReady = false;
  StreamSubscription<AuthState>? _subscription;

  bool get isLoggedIn => _isLoggedIn;
  bool get isOwner => _isOwner;

  /// False until the first author check finishes, so pages can wait
  /// instead of flashing an "access denied" state on refresh.
  bool get isReady => _isReady;

  SupabaseClient get _client => Supabase.instance.client;

  AuthProvider() {
    _refresh();
    _subscription = _client.auth.onAuthStateChange.listen((_) => _refresh());
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final loggedIn = _client.auth.currentSession != null;
    final owner = loggedIn ? await _checkOwner() : false;
    final changed = loggedIn != _isLoggedIn || owner != _isOwner || !_isReady;
    _isLoggedIn = loggedIn;
    _isOwner = owner;
    _isReady = true;
    if (changed) notifyListeners();
  }

  /// Asks the database whether the current user is the author. Returns
  /// false when the function is missing or the request fails.
  Future<bool> _checkOwner() async {
    try {
      final result = await _client.rpc('is_owner');
      return result == true;
    } catch (e) {
      debugPrint('Could not check author status: $e');
      return false;
    }
  }

  Future<void> login({required String email, required String password}) async {
    await _client.auth.signInWithPassword(email: email, password: password);
    await _refresh();
  }

  Future<void> sendPasswordReset(String email) async {
    await _client.auth.resetPasswordForEmail(email);
  }

  Future<void> logout() async {
    await _client.auth.signOut();
    await _refresh();
  }

  /// Turns a raw backend exception into something a reader can act on.
  static String friendlyError(Object error) {
    if (error is AuthException) {
      final message = error.message.toLowerCase();
      if (message.contains('invalid login')) {
        return 'Wrong email or password.';
      }
      if (message.contains('email not confirmed')) {
        return 'Please confirm your email first, then sign in.';
      }
      return error.message;
    }
    return 'Something went wrong. Check your connection and try again.';
  }
}
