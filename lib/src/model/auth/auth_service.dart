import 'package:pontis/src/contract/domain_contract.dart';

/// Result of a successful sign-up or sign-in: the user profile and its session.
typedef AuthResult = ({User user, Session session});

/// Identity backend boundary (ruling A1).
///
/// Implemented by fakes in tests and, later, by a Supabase-backed class in
/// `lib/src/data/`. All operations are asynchronous.
abstract interface class AuthService {
  /// Registers a new account with [email] and [password] and signs it in.
  Future<AuthResult> signUp(String email, String password);

  /// Authenticates with [email] and [password].
  ///
  /// Completes with an error such as [AuthenticationFailedException] if the
  /// credentials are invalid or rejected.
  Future<AuthResult> signIn(String email, String password);

  /// Ends the current session on the backend.
  Future<void> signOut();

  /// Requests a password recovery email for [email].
  Future<void> resetPassword(String email);
}
