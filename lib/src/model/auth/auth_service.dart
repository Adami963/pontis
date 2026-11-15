import 'package:pontis/src/contract/domain_contract.dart';

/// Service managing user registration, authentication, and session lifecycles.
class AuthService {
  /// Creates an [AuthService].
  AuthService();

  /// Signs up a new user with [email] and [password].
  User signUp(String email, String password) {
    throw UnimplementedError('Pending implementation.');
  }

  /// Authenticates with [email] and [password] returning an active [Session].
  ///
  /// Throws [AuthenticationFailedException] if credentials are invalid or rejected.
  Session signIn(String email, String password) {
    throw UnimplementedError('Pending implementation.');
  }

  /// Ends the current user session.
  void signOut() {
    throw UnimplementedError('Pending implementation.');
  }

  /// Sends a password reset request for [email].
  void resetPassword(String email) {
    throw UnimplementedError('Pending implementation.');
  }
}
