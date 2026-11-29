# PACKET 13C: TestScoringView + DEMO Module Test + Widget Smoke Tests (Component 4)

### CRITICAL REQUIREMENTS ###
You are an expert Flutter engineer operating on Fedora Linux.
Strictly adhere to the policies in AGENTS.md.
You may READ: lib/src/contract/domain_contract.dart, packages/mvc_framework/,
lib/src/controller/test_scoring_controller.dart, lib/src/model/test/test_scoring_model.dart,
lib/src/view/speech_evaluation_view.dart and test/widget/speech_evaluation_view_smoke_test.dart
(STYLE REFERENCES ONLY), and this packet.
You may create/modify EXACTLY these 3 files:
  1. lib/src/view/test_scoring_view.dart              (REPLACE the stub in place)
  2. lib/src/data/demo/demo_module_test.dart          (NEW, content given verbatim below)
  3. test/widget/test_scoring_view_smoke_test.dart     (NEW)
Do NOT modify any other file: no models, controllers, contract, main.dart, app_flow_shell.dart, other views,
scripts/, or other tests. Do NOT run `dart format`.
The view MUST NOT call any model mutator (startTest, selectOption, submitCurrentAnswer, nextQuestion, finishTest, ...);
it may call model GETTERS only. All input goes through ONE private `_dispatch` that calls
`widget.getController().operation(action, payload)`.
No string in lib/ may match the regex `azure.*key` (case-insensitive) or `Ocp-Apim-Subscription-Key`.
IDs (CONTRACT-MVn, CONTRACT-TV1) are DERIVED: do NOT grep the SRS for them.
You may run ONLY:
  flutter analyze
  flutter test --no-pub test/widget/test_scoring_view_smoke_test.dart
  flutter test --no-pub test/widget/
  bash scripts/guards/guard_mvc_boundaries.sh "$PWD"
NEVER run scripts/run_verify.sh, scripts/freeze_tests.sh, git add, or git commit.
### CRITICAL REQUIREMENTS ###

## Step 1: DEMO module test (create VERBATIM)
lib/src/data/demo/demo_module_test.dart:
```dart
/// DEMO ONLY: Spanish 1 module test (t-es-1) for lib/main.dart (rulings MW2, TV6).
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
```

## Step 2: The view (rulings TV0-TV5, MV1-MV4)
Replace lib/src/view/test_scoring_view.dart:
- `import 'package:flutter/material.dart' hide View;` plus mvc_framework, contract, the controller and the model.
- `class TestScoringView extends StatefulWidget implements View` with constructor
  `TestScoringView({super.key, required TestScoringController controller, required TestScoringModel model, required Test test, required String Function() userIdProvider})`.
  getController() returns TestScoringController; getModel() returns TestScoringModel;
  setController/setModel throw UnsupportedError.
- `_TestScoringViewState extends State<TestScoringView> implements ModelListener`: subscribe in initState
  (NO dispatch in initState), re-subscribe in didUpdateWidget when the model instance changes, unsubscribe in dispose,
  `modelChanged` -> `if (mounted) setState(() {});`.
- ONE `void _dispatch(String action, [Object? payload])` is the ONLY place calling `.operation(`. No try/catch.
- Body: Scaffold(appBar title = test.title) with a SingleChildScrollView.
- started = identical(model.getTest(), widget.test). userId = widget.userIdProvider().
- INTRO (not started):
  Text key 'mt_title' = test.title; Text key 'mt_info' = '<n> questions · passing score <p>%'.
  lock = model.getPrerequisiteLock(test.id). If lock != null: Card/Text key 'mt_lock' =
  'Test locked: complete <lock.uncompletedItem>' and NO 'btn_start' widget at all.
  Else: ElevatedButton key 'btn_start' text 'Start test', onPressed null when userId.trim() is empty,
  otherwise _dispatch('start', (test: widget.test, userId: userId)); when userId is blank also show
  Text key 'mt_no_user' = 'Sign in to take this test'.
- FINISHED (started && model.isFinished()): key 'mt_summary' container with
  Text 'mt_final_score' = 'Score: <attempt.score>%', Text 'mt_outcome' = 'Passed' or 'Failed',
  Text 'mt_summary_passing' = 'Passing score: <p>%', and ElevatedButton 'btn_retake' text 'Retake test'
  (same enable rule and payload as btn_start; hidden if locked).
- QUESTION (started, not finished, current question q != null):
  Text 'mt_counter' = 'Question <index+1> of <n>'; Text 'mt_score' = 'Score: <model.getScore()>%';
  Text 'mt_prompt' = q.prompt; type block:
    SimulationQuestion -> Card with Text key 'mt_scenario' = scenarioText;
    ImageQuestion -> placeholder key 'mt_image_placeholder': Icon(Icons.image) + Text 'Image: <file name>'
      where file name = Uri.parse(imageUrl).pathSegments.last (fall back to the whole url if empty);
    AudioQuestion -> Tooltip(message: 'Audio playback not available yet', child: IconButton(key 'btn_play_audio',
      icon: Icon(Icons.play_arrow), onPressed: null)).
  Options: for each option i, ListTile key 'mt_option_<i>', title = option.text,
    leading = Icon(Icons.radio_button_checked) if identical(model.getSelectedOption(), option) else Icon(Icons.radio_button_unchecked),
    onTap = submitted ? null : () => _dispatch('select', option),
    trailing = (submitted && option.isCorrect) ? Icon(Icons.check, key: Key('mt_correct_<i>')) : null.
  submitted = model.getCurrentResult() != null. After submit show Text key 'mt_result_correct' = 'Correct'
    or 'mt_result_incorrect' = 'Incorrect'.
  ElevatedButton 'btn_submit' text 'Submit': enabled only if a selection exists and not submitted -> _dispatch('submit').
  If index < n-1: ElevatedButton 'btn_next' text 'Next': enabled only if submitted -> _dispatch('next').
  If index == n-1: ElevatedButton 'btn_finish' text 'Finish': enabled only if submitted -> _dispatch('finish').
- If started, not finished and isAtEnd(): show only ElevatedButton 'btn_finish' (enabled) -> _dispatch('finish').
- No Radio/RadioListTile, no withOpacity, no DateTime.now().

## Step 3: Smoke tests (test/widget/test_scoring_view_smoke_test.dart) — EXACTLY 13 tests
Fixture (test-local): Test 't-v', title 'View Test', passingScore 50, questions in this order:
  SimulationQuestion 'qs' prompt 'What do you say?' scenarioText 'You are at a café.' options ['Un café, por favor.' (correct), 'Buenas noches.'];
  ImageQuestion 'qi' prompt 'Which word?' imageUrl 'https://example.invalid/images/perro.jpg' options ['el perro' (correct), 'el gato'];
  AudioQuestion 'qa' prompt 'What is said?' audioUrl 'https://example.invalid/audio/gracias.mp3' options ['Thank you' (correct), 'Please'].
Model: `TestScoringModel(prerequisiteCheck: (_) => lock, clock: () => DateTime.utc(2026, 3, 1, 9))` with a test-local
`PrerequisiteNotMetException? lock` (null unless a test sets it).
Spy: `class SpyTestScoringController extends TestScoringController` overriding operation to add the action to
`List<String> actions` and then call super. Pump `MaterialApp(home: TestScoringView(...))`.
Before EVERY tap: `await tester.ensureVisible(finder); await tester.pump();` then tap, then `await tester.pump();`.
NEVER use pumpAndSettle. Enabled/disabled = `tester.widget<ButtonStyleButton>(find.byKey(...)).onPressed != null`
(for btn_play_audio use `tester.widget<IconButton>(...)`). Setup steps that are not under test may call
`controller.operation(...)` directly, then pump.
Names: 'CONTRACT-MVn: ...' inside group('CONTRACT-MVn'); 'CONTRACT-TV1: ...' inside group('CONTRACT-TV1').
 CONTRACT-MV1 (3):
  a. lock = PrerequisiteNotMetException('m-v', 'c-v2'); pump -> 'mt_lock' text contains 'c-v2'; 'btn_start' findsNothing.
  b. unlocked, userId 'u-1' -> btn_start enabled; tap it -> actions == ['start']; 'mt_counter' text == 'Question 1 of 3'.
  c. userIdProvider returns '' -> btn_start disabled; 'mt_no_user' findsOneWidget.
 CONTRACT-MV2 (3):
  a. start -> 'mt_scenario' text == 'You are at a café.'; 'mt_prompt' text == 'What do you say?'.
  b. start; controller.operation('next') -> 'mt_image_placeholder' findsOneWidget; find.textContaining('perro.jpg') findsOneWidget.
  c. start; next; next -> btn_play_audio onPressed is null; find.byTooltip('Audio playback not available yet') findsOneWidget.
 CONTRACT-MV3 (3):
  a. start; tap 'mt_option_0' -> actions.last == 'select'; model.getSelectedOption()!.text == 'Un café, por favor.';
     find.descendant(of: mt_option_0, matching: find.byIcon(Icons.radio_button_checked)) findsOneWidget.
  b. start; tap 'mt_option_1'; tap 'btn_submit' -> actions contains 'submit'; 'mt_result_incorrect' findsOneWidget;
     'mt_correct_0' findsOneWidget.
  c. start; tap mt_option_1; tap btn_submit; n = actions.length; tap mt_option_0 -> actions.length == n;
     model.getSelectedOption()!.text == 'Buenas noches.'.
 CONTRACT-MV4 (3):
  a. start -> btn_next disabled; tap mt_option_0; tap btn_submit -> btn_next enabled.
  b. start; for each question: tap mt_option_0, tap btn_submit, then tap btn_next (or btn_finish on question 3; assert
     btn_next findsNothing there) -> 'mt_summary' findsOneWidget; 'mt_final_score' text == 'Score: 100%';
     'mt_outcome' text == 'Passed'; 'mt_summary_passing' text == 'Passing score: 50%'.
  c. after finishing as in b, tap 'btn_retake' -> actions.last == 'start'; 'mt_counter' text == 'Question 1 of 3'.
 CONTRACT-TV1 (1):
  a. a TestScoringView instance (not pumped): setController(SpyTestScoringController()) throws UnsupportedError;
     setModel(TestScoringModel()) throws UnsupportedError.

## Step 4: Verification
  flutter analyze                                                    (No issues found!)
  flutter test --no-pub test/widget/test_scoring_view_smoke_test.dart (13 pass)
  flutter test --no-pub test/widget/                                 (all pass)
  bash scripts/guards/guard_mvc_boundaries.sh "$PWD"                 (GUARD PASSED)

### CRITICAL REQUIREMENTS ###
Only the 3 files listed may change. The view calls model getters only and dispatches only via _dispatch.
Do NOT run run_verify.sh, freeze_tests.sh, git add, or git commit. Do NOT run a formatter.
Report exactly: "VIEW COMPLETE: 13/13 smoke tests pass; widget suite green; MVC guard passed. Awaiting human review."
Then pause and wait for human review.
### CRITICAL REQUIREMENTS ###
