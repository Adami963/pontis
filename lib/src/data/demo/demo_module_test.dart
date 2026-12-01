/// DEMO ONLY: Spanish 1 module test (t-es-1) for the composition root (rulings MW2, TV6).
///
/// Temporary demonstration data, never used by tests. Replace when real test
/// content is loaded. passingScore 70 is a DEMO data choice: SRS HCR-5 states
/// no numeric threshold. URLs are placeholders and are never fetched
/// (image loading and audio playback are deferred).
library;

import 'package:pontis/src/contract/domain_contract.dart';

/// Test id of the DEMO module test; matches module m-es-1 in the DEMO outline.
const String demoModuleTestId = 't-es-1';

/// Returns the DEMO Spanish 1 module test (4 single-answer questions).
Test demoModuleTest() {
  return const Test(
    id: demoModuleTestId,
    title: 'Spanish 1 Test',
    passingScore: 70,
    questions: <Question>[
      ImageQuestion(
        id: 'q-es-1',
        prompt: 'Which word matches the picture?',
        imageUrl: 'https://example.invalid/images/perro.jpg',
        options: <AnswerOption>[
          AnswerOption(text: 'el perro', isCorrect: true),
          AnswerOption(text: 'el gato', isCorrect: false),
          AnswerOption(text: 'el pájaro', isCorrect: false),
          AnswerOption(text: 'el caballo', isCorrect: false),
        ],
      ),
      SimulationQuestion(
        id: 'q-es-2',
        prompt: 'What do you say?',
        scenarioText: 'You are at a café and want to order a coffee.',
        options: <AnswerOption>[
          AnswerOption(text: 'Un café, por favor.', isCorrect: true),
          AnswerOption(text: 'Buenas noches.', isCorrect: false),
          AnswerOption(text: 'Me llamo Ana.', isCorrect: false),
          AnswerOption(text: '¿Dónde está el baño?', isCorrect: false),
        ],
      ),
      SimulationQuestion(
        id: 'q-es-3',
        prompt: 'What do you ask?',
        scenarioText: 'You are lost and need to find the train station.',
        options: <AnswerOption>[
          AnswerOption(text: '¿Dónde está la estación de tren?', isCorrect: true),
          AnswerOption(text: '¿Cuánto cuesta?', isCorrect: false),
          AnswerOption(text: 'Hasta luego.', isCorrect: false),
          AnswerOption(text: 'Tengo hambre.', isCorrect: false),
        ],
      ),
      AudioQuestion(
        id: 'q-es-4',
        prompt: 'What does the speaker say? (DEMO: audio unavailable; the speaker says "gracias".)',
        audioUrl: 'https://example.invalid/audio/gracias.mp3',
        options: <AnswerOption>[
          AnswerOption(text: 'Thank you', isCorrect: true),
          AnswerOption(text: 'Please', isCorrect: false),
          AnswerOption(text: 'Hello', isCorrect: false),
          AnswerOption(text: 'Goodbye', isCorrect: false),
        ],
      ),
    ],
  );
}
