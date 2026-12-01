import 'dart:async';

import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';

/// MVC Controller translating user intents into [UserProgressModel] mutations.
///
/// Actions (ruling P9): 'load' (String userId), 'recordClass'
/// (`({String classId, int completedItems})`), 'recordAttempt' ([TestAttempt]),
/// 'sync' (fire-and-forget), 'purge' (non-blank String userId; S-H5).
class UserProgressController extends AbstractController {
  /// Creates a [UserProgressController].
  UserProgressController();

  @override
  void operation(String action, [dynamic parameter]) {
    final model = getModel();
    if (model is! UserProgressModel) {
      throw StateError(
          'UserProgressController: no UserProgressModel has been injected.');
    }

    switch (action) {
      case 'load':
        if (parameter is! String || parameter.trim().isEmpty) {
          throw ArgumentError.value(parameter, 'parameter',
              "Action 'load' requires a non-blank String userId.");
        }
        model.loadProgress(parameter);
      case 'recordClass':
        if (parameter is! ({String classId, int completedItems})) {
          throw ArgumentError.value(parameter, 'parameter',
              "Action 'recordClass' requires ({String classId, int completedItems}).");
        }
        if (parameter.classId.trim().isEmpty) {
          throw ArgumentError.value(parameter, 'parameter',
              "Action 'recordClass' requires a non-blank classId.");
        }
        if (parameter.completedItems < 0) {
          throw ArgumentError.value(parameter, 'parameter',
              "Action 'recordClass' requires completedItems >= 0.");
        }
        model.recordClassProgress(parameter.classId, parameter.completedItems);
      case 'recordAttempt':
        if (parameter is! TestAttempt) {
          throw ArgumentError.value(parameter, 'parameter',
              "Action 'recordAttempt' requires a TestAttempt.");
        }
        model.recordTestAttempt(parameter);
      case 'sync':
        unawaited(model.syncPendingProgress());
      case 'purge':
        if (parameter is! String || parameter.trim().isEmpty) {
          throw ArgumentError.value(parameter, 'parameter',
              "Action 'purge' requires a non-blank String userId.");
        }
        model.purgeUserData(parameter);
      default:
        throw UnsupportedError(
            "UserProgressController: unknown action '$action'.");
    }
  }
}
