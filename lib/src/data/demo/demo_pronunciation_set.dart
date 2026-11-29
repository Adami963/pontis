/// DEMO ONLY: pronunciation phrase set for class c-es-3 (ruling SV9).
///
/// Temporary demonstration data; phrases contain no punctuation; reference
/// audio deferred (PR6). Never used by model or controller tests.
library;

import 'package:pontis/src/contract/domain_contract.dart';

/// Curriculum class id this demo set belongs to.
const String demoPronunciationClassId = 'c-es-3';

/// Returns the four DEMO ONLY pronunciation exercises.
List<PronunciationExercise> demoPronunciationSet() => _demoSet;

const List<PronunciationExercise> _demoSet = <PronunciationExercise>[
  PronunciationExercise(phrase: 'hola', referenceAudioUrl: ''),
  PronunciationExercise(phrase: 'buenos días', referenceAudioUrl: ''),
  PronunciationExercise(phrase: 'gracias', referenceAudioUrl: ''),
  PronunciationExercise(phrase: 'por favor', referenceAudioUrl: ''),
];
