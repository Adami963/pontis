import 'dart:async';

import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/model/auth/auth_session_model.dart';

/// MVC Controller processing user authentication, sign-in, and account actions.
///
/// Actions: 'signUp', 'signIn' (payload `({String email, String password})`),
/// 'signOut', 'resetPassword' (payload `String` email), 'requestDeletion',
/// 'cancelDeletion', 'confirmDeletion'. Async model operations are fired with
/// `unawaited`; the model records busy state and failures (ruling A1).
class AuthSessionController extends AbstractController {
  /// Creates an [AuthSessionController].
  AuthSessionController();

  @override
  void operation(String action, [dynamic parameter]) {
    final model = getModel();
    if (model is! AuthSessionModel) {
      throw StateError(
          'AuthSessionController: an AuthSessionModel must be injected before operation("$action").');
    }

    switch (action) {
      case 'signUp':
        unawaited(_withCredentials(action, parameter, model.signUp));
      case 'signIn':
        unawaited(_withCredentials(action, parameter, model.signIn));
      case 'signOut':
        unawaited(model.signOut());
      case 'resetPassword':
        if (parameter is! String || parameter.trim().isEmpty) {
          throw ArgumentError.value(parameter, 'parameter',
              'Action "resetPassword" requires a non-blank email String.');
        }
        unawaited(model.resetPassword(parameter));
      case 'requestDeletion':
        model.requestAccountDeletion();
      case 'cancelDeletion':
        model.cancelAccountDeletion();
      case 'confirmDeletion':
        unawaited(model.confirmAccountDeletion());
      default:
        throw UnsupportedError(
            'AuthSessionController: unknown action "$action".');
    }
  }

  /// Validates a credentials payload, then calls [call] with its values.
  ///
  /// Throws [ArgumentError] synchronously if [parameter] is not a
  /// `({String email, String password})` record or either field is blank.
  static Future<void> _withCredentials(String action, Object? parameter,
      Future<void> Function(String email, String password) call) {
    if (parameter is! ({String email, String password})) {
      throw ArgumentError.value(parameter, 'parameter',
          'Action "$action" requires a ({String email, String password}) record.');
    }
    if (parameter.email.trim().isEmpty || parameter.password.trim().isEmpty) {
      throw ArgumentError.value(parameter, 'parameter',
          'Action "$action" requires a non-blank email and password.');
    }
    return call(parameter.email, parameter.password);
  }
}
