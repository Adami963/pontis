/// DEMO ONLY: fill-in-the-blank exercise set for class c-es-2 (ruling FV7).
///
/// Temporary demonstration data until a Tatoeba content source exists
/// (open issues 29 and 31). Every blank is a standalone `___` token with no
/// attached punctuation. Never used by model or controller tests.
library;

import 'package:pontis/src/contract/domain_contract.dart';

/// Curriculum class id this demo set belongs to (DEMO outline: itemCount 5).
const String demoFillInBlankClassId = 'c-es-2';

/// Returns the five DEMO ONLY exercises with their word banks.
List<({FillInBlankExercise exercise, List<WordTile> wordBank})>
    demoFillInBlankSet() => _demoSet;

const List<({FillInBlankExercise exercise, List<WordTile> wordBank})> _demoSet =
    <({FillInBlankExercise exercise, List<WordTile> wordBank})>[
  (
    exercise: FillInBlankExercise(
      id: 'fib-es-2-1',
      prompt: 'Complete the sentence',
      hint: 'beber, 1st person singular',
      sentence: Sentence(
        text: 'Yo ___ agua',
        translation: 'I drink water',
        languageCode: 'es',
        blanks: <Blank>[Blank(position: 1, correctAnswer: 'bebo')],
      ),
    ),
    wordBank: <WordTile>[
      WordTile(id: 'fib-es-2-1-bebo', text: 'bebo'),
      WordTile(id: 'fib-es-2-1-como', text: 'como', isDistractor: true),
      WordTile(id: 'fib-es-2-1-vivo', text: 'vivo', isDistractor: true),
    ],
  ),
  (
    exercise: FillInBlankExercise(
      id: 'fib-es-2-2',
      prompt: 'Complete the sentence',
      hint: 'vivir, 3rd person singular',
      sentence: Sentence(
        text: 'Ella ___ en Madrid',
        translation: 'She lives in Madrid',
        languageCode: 'es',
        blanks: <Blank>[Blank(position: 1, correctAnswer: 'vive')],
      ),
    ),
    wordBank: <WordTile>[
      WordTile(id: 'fib-es-2-2-vive', text: 'vive'),
      WordTile(id: 'fib-es-2-2-come', text: 'come', isDistractor: true),
      WordTile(id: 'fib-es-2-2-habla', text: 'habla', isDistractor: true),
    ],
  ),
  (
    exercise: FillInBlankExercise(
      id: 'fib-es-2-3',
      prompt: 'Complete the sentence',
      hint: 'hablar, 1st person plural',
      sentence: Sentence(
        text: 'Nosotros ___ español',
        translation: 'We speak Spanish',
        languageCode: 'es',
        blanks: <Blank>[Blank(position: 1, correctAnswer: 'hablamos')],
      ),
    ),
    wordBank: <WordTile>[
      WordTile(id: 'fib-es-2-3-hablamos', text: 'hablamos'),
      WordTile(id: 'fib-es-2-3-comemos', text: 'comemos', isDistractor: true),
      WordTile(id: 'fib-es-2-3-vivimos', text: 'vivimos', isDistractor: true),
    ],
  ),
  (
    exercise: FillInBlankExercise(
      id: 'fib-es-2-4',
      prompt: 'Complete the sentence',
      hint: 'beber, 3rd person singular',
      sentence: Sentence(
        text: 'El gato ___ leche',
        translation: 'The cat drinks milk',
        languageCode: 'es',
        blanks: <Blank>[Blank(position: 2, correctAnswer: 'bebe')],
      ),
    ),
    wordBank: <WordTile>[
      WordTile(id: 'fib-es-2-4-bebe', text: 'bebe'),
      WordTile(id: 'fib-es-2-4-duerme', text: 'duerme', isDistractor: true),
      WordTile(id: 'fib-es-2-4-canta', text: 'canta', isDistractor: true),
    ],
  ),
  (
    exercise: FillInBlankExercise(
      id: 'fib-es-2-5',
      prompt: 'Complete the sentence',
      hint: 'comer and comprar, 3rd person singular',
      sentence: Sentence(
        text: 'Mi hermano ___ pan y ___ queso',
        translation: 'My brother eats bread and buys cheese',
        languageCode: 'es',
        blanks: <Blank>[
          Blank(position: 2, correctAnswer: 'come'),
          Blank(position: 5, correctAnswer: 'compra'),
        ],
      ),
    ),
    wordBank: <WordTile>[
      WordTile(id: 'fib-es-2-5-come', text: 'come'),
      WordTile(id: 'fib-es-2-5-compra', text: 'compra'),
      WordTile(id: 'fib-es-2-5-bebe', text: 'bebe', isDistractor: true),
      WordTile(id: 'fib-es-2-5-canta', text: 'canta', isDistractor: true),
    ],
  ),
];
