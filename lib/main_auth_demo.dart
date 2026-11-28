import 'package:flutter/material.dart';
import 'package:pontis/src/controller/auth_session_controller.dart';
import 'package:pontis/src/data/demo/in_memory_demo_auth_service.dart';
import 'package:pontis/src/model/auth/auth_session_model.dart';
import 'package:pontis/src/view/auth_session_view.dart';

/// TEMPORARY Component 5 demo entry; run with
/// `flutter run -d linux -t lib/main_auth_demo.dart`; removed in packet 14f.
void main() {
  final InMemoryDemoAuthService demo = InMemoryDemoAuthService();
  final AuthSessionModel model = AuthSessionModel(demo, demo);
  final AuthSessionController controller = AuthSessionController()
    ..setModel(model);
  final AuthSessionView view = AuthSessionView(
    controller: controller,
    model: model,
  );
  controller.setView(view);
  runApp(MaterialApp(title: 'Pontis (auth demo)', home: view));
}
