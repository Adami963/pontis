import 'package:flutter/material.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/flashcard_controller.dart';
import 'package:pontis/src/model/flashcard/flashcard_model.dart';
import 'package:pontis/src/model/flashcard/fsrs_scheduler.dart';
import 'package:pontis/src/view/flashcard_view.dart';

/// TEMPORARY demo deck (Phase 6, Component 1). Replace when a real content
/// source exists (getDueCards and Supabase loading are deferred).
const List<Flashcard> _demoDeck = <Flashcard>[
  Flashcard(id: 'demo-1', frontText: 'Hola', backText: 'Hello', audioUrl: ''),
  Flashcard(id: 'demo-2', frontText: 'Gracias', backText: 'Thank you', audioUrl: ''),
  Flashcard(id: 'demo-3', frontText: 'Por favor', backText: 'Please', audioUrl: ''),
];

void main() {
  // MVC wiring: model -> controller -> (load via controller) -> view.
  final FlashcardModel model = FlashcardModel(FSRSScheduler());
  final FlashcardController controller = FlashcardController()..setModel(model);
  controller.operation('load', _demoDeck);
  final FlashcardView view = FlashcardView(controller: controller, model: model);
  controller.setView(view);
  runApp(MaterialApp(title: 'Pontis', home: view));
}
