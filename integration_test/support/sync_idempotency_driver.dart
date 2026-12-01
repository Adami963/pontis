import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/entrypoint/pontis_app_main.dart';

import 'gated_progress_sync_service.dart';
import 'scenario_driver.dart';

/// Builds the app with the S-A1 config and a [GatedProgressSyncService].
Future<({PontisAppWiring wiring, GatedProgressSyncService sync})>
    buildGatedApp(WidgetTester tester) async {
  final GatedProgressSyncService sync = GatedProgressSyncService();
  final PontisAppWiring wiring = PontisAppMain.build(
    PontisAppConfig(
      authDelay: Duration.zero,
      speechLatency: Duration.zero,
      denyFirstMicStartAtPhraseIndex: null,
      progressSyncService: sync,
    ),
  );
  await tester.pumpWidget(wiring.app);
  await pumpUntil(tester, find.byKey(const Key('field_email')));
  return (wiring: wiring, sync: sync);
}

/// Label shown by progress_pending_count for [n] pending items.
String pendingText(int n) => 'Pending sync: $n';

/// Entity ids of [items], in order.
List<String> entityIdsOf(List<SyncQueueItem> items) =>
    <String>[for (final SyncQueueItem i in items) i.record.entityId];

/// Queue item ids of [items].
Set<String> idsOf(List<SyncQueueItem> items) =>
    <String>{for (final SyncQueueItem i in items) i.id};
