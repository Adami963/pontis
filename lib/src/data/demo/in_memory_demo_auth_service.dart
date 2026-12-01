/// DEMO ONLY: in-memory auth backend for the app composition root (Component 5 app flow).
///
/// This implementation is not secure, not persistent, and never used by tests.
/// It will be replaced by the Supabase-backed authentication service.
library;

import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/auth/account_deletion_service.dart';
import 'package:pontis/src/model/auth/auth_service.dart';

/// In-memory demonstration implementation of [AuthService] and
/// [AccountDeletionService] with a configurable simulated latency.
class InMemoryDemoAuthService implements AuthService, AccountDeletionService {
  final Duration _delay;
  final Map<String, ({String password, User user})> _accounts =
      <String, ({String password, User user})>{};
  int _nextId = 1;

  /// Creates an [InMemoryDemoAuthService] with the simulated [delay].
  InMemoryDemoAuthService({
    Duration delay = const Duration(milliseconds: 600),
  }) : _delay = delay;

  @override
  Future<AuthResult> signUp(String email, String password) async {
    await Future<void>.delayed(_delay);
    if (_accounts.containsKey(email)) {
      throw const AuthenticationFailedException(
        'An account with this email already exists.',
      );
    }
    if (password.length < 6) {
      throw const AuthenticationFailedException(
        'Password must be at least 6 characters.',
      );
    }
    final int n = _nextId++;
    final DateTime now = DateTime.now().toUtc();
    final int atIndex = email.indexOf('@');
    final String displayName = atIndex > 0 ? email.substring(0, atIndex) : email;
    final User user = User(
      id: 'demo-$n',
      email: email,
      displayName: displayName,
      createdAt: now,
    );
    _accounts[email] = (password: password, user: user);
    final Session session = Session(
      token: 'demo-token-$n',
      expiresAt: now.add(const Duration(hours: 1)),
    );
    return (user: user, session: session);
  }

  @override
  Future<AuthResult> signIn(String email, String password) async {
    await Future<void>.delayed(_delay);
    final ({String password, User user})? entry = _accounts[email];
    if (entry == null || entry.password != password) {
      throw const AuthenticationFailedException(
        'Invalid email or password.',
      );
    }
    final int n = _nextId++;
    final DateTime now = DateTime.now().toUtc();
    final Session session = Session(
      token: 'demo-token-$n',
      expiresAt: now.add(const Duration(hours: 1)),
    );
    return (user: entry.user, session: session);
  }

  @override
  Future<void> signOut() async {
    await Future<void>.delayed(_delay);
  }

  @override
  Future<void> resetPassword(String email) async {
    await Future<void>.delayed(_delay);
  }

  @override
  Future<void> eraseAccount(String userId) async {
    await Future<void>.delayed(_delay);
    _accounts.removeWhere(
      (_, ({String password, User user}) entry) => entry.user.id == userId,
    );
  }
}
