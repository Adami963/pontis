import 'package:flutter/material.dart' hide View;
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/auth_session_controller.dart';
import 'package:pontis/src/model/auth/auth_session_model.dart';

/// MVC View for SRS 3.2.5 sign-in, registration, and account deletion.
///
/// The controller and model are injected through the constructor because
/// Flutter widgets are immutable; [setController] and [setModel] therefore
/// throw. The widget's [State] is the [ModelListener]: it subscribes in
/// initState, unsubscribes in dispose, and rebuilds on every [ModelEvent].
/// Every user action is dispatched through [AuthSessionController.operation].
class AuthSessionView extends StatefulWidget implements View {
  final AuthSessionController _controller;
  final AuthSessionModel _model;

  /// Creates an [AuthSessionView] bound to [controller] and [model].
  const AuthSessionView({
    super.key,
    required AuthSessionController controller,
    required AuthSessionModel model,
  })  : _controller = controller,
        _model = model;

  @override
  AuthSessionController getController() => _controller;

  @override
  void setController(Controller controller) {
    throw UnsupportedError(
      'AuthSessionView: the controller is injected via the constructor.',
    );
  }

  @override
  AuthSessionModel getModel() => _model;

  @override
  void setModel(Model model) {
    throw UnsupportedError(
      'AuthSessionView: the model is injected via the constructor.',
    );
  }

  @override
  State<AuthSessionView> createState() => _AuthSessionViewState();
}

class _AuthSessionViewState extends State<AuthSessionView>
    implements ModelListener {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _resetNoticeVisible = false;

  @override
  void initState() {
    super.initState();
    widget.getModel().addModelListener(this);
  }

  @override
  void didUpdateWidget(covariant AuthSessionView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.getModel(), widget.getModel())) {
      oldWidget.getModel().removeModelListener(this);
      widget.getModel().addModelListener(this);
    }
  }

  @override
  void dispose() {
    widget.getModel().removeModelListener(this);
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  void modelChanged(ModelEvent event) {
    final AuthSessionModel model = widget.getModel();
    if (event.message == 'resetPassword' &&
        !model.isBusy() &&
        model.getLastError() == null) {
      _resetNoticeVisible = true;
    }
    if (mounted) {
      setState(() {});
    }
  }

  /// The ONLY path from user input to the MVC system.
  void _dispatch(String action, [Object? payload]) {
    _resetNoticeVisible = false;
    widget.getController().operation(action, payload);
  }

  @override
  Widget build(BuildContext context) {
    final AuthSessionModel model = widget.getModel();
    final bool busy = model.isBusy();
    final Exception? error = model.getLastError();
    final bool authenticated = model.isAuthenticated();
    final User? user = model.getCurrentUser();
    final bool pendingDeletion = model.isPendingDeletion();

    final String email = _emailController.text.trim();
    final String password = _passwordController.text;
    final bool hasEmail = email.isNotEmpty;
    final bool hasCredentials = hasEmail && password.trim().isNotEmpty;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Pontis')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (busy) ...<Widget>[
                  const LinearProgressIndicator(key: Key('auth_progress')),
                  const SizedBox(height: 16),
                ],
                if (error != null) ...<Widget>[
                  Text(
                    error is PontisDomainException
                        ? error.message
                        : 'Something went wrong. Please try again.',
                    key: const Key('auth_error'),
                    style: TextStyle(color: colorScheme.error),
                  ),
                  const SizedBox(height: 16),
                ],
                if (!authenticated) ...<Widget>[
                  TextField(
                    key: const Key('field_email'),
                    controller: _emailController,
                    decoration: const InputDecoration(labelText: 'Email'),
                    keyboardType: TextInputType.emailAddress,
                    enabled: !busy,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('field_password'),
                    controller: _passwordController,
                    decoration: const InputDecoration(labelText: 'Password'),
                    obscureText: true,
                    enabled: !busy,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    key: const Key('btn_sign_in'),
                    onPressed: (!busy && hasCredentials)
                        ? () => _dispatch(
                              'signIn',
                              (email: email, password: password),
                            )
                        : null,
                    child: const Text('Sign in'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    key: const Key('btn_sign_up'),
                    onPressed: (!busy && hasCredentials)
                        ? () => _dispatch(
                              'signUp',
                              (email: email, password: password),
                            )
                        : null,
                    child: const Text('Create account'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    key: const Key('btn_forgot_password'),
                    onPressed: (!busy && hasEmail)
                        ? () => _dispatch('resetPassword', email)
                        : null,
                    child: const Text('Forgot password?'),
                  ),
                  if (_resetNoticeVisible) ...<Widget>[
                    const SizedBox(height: 12),
                    const Text(
                      'If an account exists for that email, a reset link has been sent.',
                      key: Key('auth_reset_notice'),
                    ),
                  ],
                ] else ...<Widget>[
                  Text(
                    'Signed in as ${user?.email ?? ''}',
                    key: const Key('auth_signed_in_email'),
                  ),
                  const SizedBox(height: 20),
                  if (!pendingDeletion) ...<Widget>[
                    ElevatedButton(
                      key: const Key('btn_sign_out'),
                      onPressed: !busy ? () => _dispatch('signOut') : null,
                      child: const Text('Sign out'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      key: const Key('btn_delete_account'),
                      onPressed:
                          !busy ? () => _dispatch('requestDeletion') : null,
                      child: const Text('Delete account'),
                    ),
                  ] else ...<Widget>[
                    Text(
                      'Deleting your account is permanent and cannot be undone. All of your progress will be erased.',
                      key: const Key('auth_delete_warning'),
                      style: TextStyle(color: colorScheme.error),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      key: const Key('btn_delete_confirm'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.error,
                        foregroundColor: colorScheme.onError,
                      ),
                      onPressed:
                          !busy ? () => _dispatch('confirmDeletion') : null,
                      child: const Text('Delete permanently'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      key: const Key('btn_delete_cancel'),
                      onPressed:
                          !busy ? () => _dispatch('cancelDeletion') : null,
                      child: const Text('Cancel'),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
