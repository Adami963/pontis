/// DEMO ONLY: temporary entry point showcasing UserProgressView.
///
/// This file is temporary (removed in Packet 15g) and is never used by tests.
library;

import 'package:flutter/material.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/data/demo/demo_curriculum_outline.dart';
import 'package:pontis/src/data/demo/demo_progress_sync_service.dart';
import 'package:pontis/src/model/progress/completion_rules_engine.dart';
import 'package:pontis/src/model/progress/sync_queue_manager.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';
import 'package:pontis/src/view/user_progress_view.dart';

/// Launches the temporary progress dashboard demo using DEMO ONLY data.
void main() {
  final CompletionRulesEngine engine = CompletionRulesEngine();
  final SyncQueueManager queue = SyncQueueManager(DemoProgressSyncService());
  final UserProgressModel model = UserProgressModel(
    engine,
    queue,
    demoCurriculumOutline,
  );
  final UserProgressController controller = UserProgressController()
    ..setModel(model);

  controller.operation('load', 'demo-user');
  controller.operation('recordClass', (classId: 'c-es-1', completedItems: 10));
  controller.operation('recordClass', (classId: 'c-es-3', completedItems: 4));
  controller.operation(
    'recordAttempt',
    TestAttempt(
      id: 'demo-a1',
      testId: 't-fr-1',
      userId: 'demo-user',
      startedAt: DateTime.utc(2026, 1, 1),
      score: 70,
      passed: false,
    ),
  );

  final UserProgressView view = UserProgressView(
    controller: controller,
    model: model,
    outline: demoCurriculumOutline,
  );
  controller.setView(view);

  runApp(
    MaterialApp(
      title: 'Pontis',
      home: view,
    ),
  );
}
