import 'package:flutter/material.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/onboarding_controller.dart';
import 'package:pontis/src/model/onboarding/onboarding_flow.dart';
import 'package:pontis/src/model/onboarding/onboarding_model.dart';
import 'package:pontis/src/view/onboarding_view.dart';

/// TEMPORARY Component 5 demo entry; run with
/// `flutter run -d linux -t lib/main_onboarding_demo.dart`; removed in packet 14g.
void main() {
  final OnboardingModel model = OnboardingModel(
    OnboardingFlow(),
    const UserPreferences(selectedLanguageCode: '', experienceLevel: ''),
  );
  final OnboardingController controller = OnboardingController()
    ..setModel(model);
  final OnboardingView view = OnboardingView(
    controller: controller,
    model: model,
  );
  controller.setView(view);
  runApp(MaterialApp(title: 'Pontis (onboarding demo)', home: view));
}
