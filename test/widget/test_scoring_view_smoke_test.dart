import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/test_scoring_controller.dart';
import 'package:pontis/src/model/test/test_scoring_model.dart';
import 'package:pontis/src/view/test_scoring_view.dart';

class SpyTestScoringController extends TestScoringController {
  final List<String> actions = <String>[];

  @override
  void operation(String action, [Object? parameter]) {
    actions.add(action);
    super.operation(action, parameter);
  }
}

const Test _fixtureTest = Test(
  id: 't-v',
  title: 'View Test',
  passingScore: 50,
  questions: <Question>[
    SimulationQuestion(
      id: 'qs',
      prompt: 'What do you say?',
      scenarioText: 'You are at a café.',
      options: <AnswerOption>[
        AnswerOption(text: 'Un café, por favor.', isCorrect: true),
        AnswerOption(text: 'Buenas noches.', isCorrect: false),
      ],
    ),
    ImageQuestion(
      id: 'qi',
      prompt: 'Which word?',
      imageUrl: 'https://example.invalid/images/perro.jpg',
      options: <AnswerOption>[
        AnswerOption(text: 'el perro', isCorrect: true),
        AnswerOption(text: 'el gato', isCorrect: false),
      ],
    ),
    AudioQuestion(
      id: 'qa',
      prompt: 'What is said?',
      audioUrl: 'https://example.invalid/audio/gracias.mp3',
      options: <AnswerOption>[
        AnswerOption(text: 'Thank you', isCorrect: true),
        AnswerOption(text: 'Please', isCorrect: false),
      ],
    ),
  ],
);

typedef _Harness = ({
  TestScoringModel model,
  SpyTestScoringController controller,
});

Future<_Harness> _pumpView(
  WidgetTester tester, {
  PrerequisiteNotMetException? Function()? lockProvider,
  String Function()? userIdProvider,
}) async {
  final TestScoringModel model = TestScoringModel(
    prerequisiteCheck: (_) => lockProvider?.call(),
    clock: () => DateTime.utc(2026, 3, 1, 9),
  );
  final SpyTestScoringController spy = SpyTestScoringController()
    ..setModel(model);

  await tester.pumpWidget(
    MaterialApp(
      home: TestScoringView(
        controller: spy,
        model: model,
        test: _fixtureTest,
        userIdProvider: userIdProvider ?? () => 'u-1',
      ),
    ),
  );
  await tester.pump();

  return (model: model, controller: spy);
}

Future<void> _tapKey(WidgetTester tester, String keyName) async {
  final Finder finder = find.byKey(Key(keyName));
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

bool _isButtonEnabled(WidgetTester tester, String keyName) {
  return tester
          .widget<ButtonStyleButton>(find.byKey(Key(keyName)))
          .onPressed !=
      null;
}

Future<void> _completeAllCorrect(WidgetTester tester) async {
  for (int i = 0; i < _fixtureTest.questions.length; i++) {
    await _tapKey(tester, 'mt_option_0');
    await _tapKey(tester, 'btn_submit');
    if (i < _fixtureTest.questions.length - 1) {
      await _tapKey(tester, 'btn_next');
    } else {
      expect(find.byKey(const Key('btn_next')), findsNothing);
      await _tapKey(tester, 'btn_finish');
    }
  }
}

void main() {
  group('CONTRACT-MV1', () {
    testWidgets(
      'CONTRACT-MV1: prerequisite lock shows uncompleted item and hides start button',
      (WidgetTester tester) async {
        PrerequisiteNotMetException? lock =
            const PrerequisiteNotMetException('m-v', 'c-v2');
        await _pumpView(tester, lockProvider: () => lock);

        final Text lockText =
            tester.widget<Text>(find.byKey(const Key('mt_lock')));
        expect(lockText.data, contains('c-v2'));
        expect(find.byKey(const Key('btn_start')), findsNothing);
      },
    );

    testWidgets(
      'CONTRACT-MV1: unlocked test with valid user enables start and shows first question',
      (WidgetTester tester) async {
        final _Harness harness = await _pumpView(
          tester,
          userIdProvider: () => 'u-1',
        );

        expect(_isButtonEnabled(tester, 'btn_start'), isTrue);
        await _tapKey(tester, 'btn_start');

        expect(harness.controller.actions, <String>['start']);
        expect(
          tester.widget<Text>(find.byKey(const Key('mt_counter'))).data,
          'Question 1 of 3',
        );
      },
    );

    testWidgets(
      'CONTRACT-MV1: blank user id disables start button and shows sign-in prompt',
      (WidgetTester tester) async {
        await _pumpView(tester, userIdProvider: () => '');

        expect(_isButtonEnabled(tester, 'btn_start'), isFalse);
        expect(find.byKey(const Key('mt_no_user')), findsOneWidget);
      },
    );
  });

  group('CONTRACT-MV2', () {
    testWidgets(
      'CONTRACT-MV2: simulation question displays scenario text and prompt',
      (WidgetTester tester) async {
        final _Harness harness = await _pumpView(tester);
        harness.controller.operation('start', (test: _fixtureTest, userId: 'u-1'));
        await tester.pump();

        expect(
          tester.widget<Text>(find.byKey(const Key('mt_scenario'))).data,
          'You are at a café.',
        );
        expect(
          tester.widget<Text>(find.byKey(const Key('mt_prompt'))).data,
          'What do you say?',
        );
      },
    );

    testWidgets(
      'CONTRACT-MV2: image question displays placeholder with file name',
      (WidgetTester tester) async {
        final _Harness harness = await _pumpView(tester);
        harness.controller.operation('start', (test: _fixtureTest, userId: 'u-1'));
        harness.controller.operation('next');
        await tester.pump();

        expect(find.byKey(const Key('mt_image_placeholder')), findsOneWidget);
        expect(find.textContaining('perro.jpg'), findsOneWidget);
      },
    );

    testWidgets(
      'CONTRACT-MV2: audio question displays disabled play button with tooltip',
      (WidgetTester tester) async {
        final _Harness harness = await _pumpView(tester);
        harness.controller.operation('start', (test: _fixtureTest, userId: 'u-1'));
        harness.controller.operation('next');
        harness.controller.operation('next');
        await tester.pump();

        final IconButton playButton = tester.widget<IconButton>(
          find.byKey(const Key('btn_play_audio')),
        );
        expect(playButton.onPressed, isNull);
        expect(
          find.byTooltip('Audio playback not available yet'),
          findsOneWidget,
        );
      },
    );
  });

  group('CONTRACT-MV3', () {
    testWidgets(
      'CONTRACT-MV3: tapping an option dispatches select and marks radio checked',
      (WidgetTester tester) async {
        final _Harness harness = await _pumpView(tester);
        harness.controller.operation('start', (test: _fixtureTest, userId: 'u-1'));
        await tester.pump();

        await _tapKey(tester, 'mt_option_0');

        expect(harness.controller.actions.last, 'select');
        expect(
          harness.model.getSelectedOption()!.text,
          'Un café, por favor.',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('mt_option_0')),
            matching: find.byIcon(Icons.radio_button_checked),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'CONTRACT-MV3: submitting wrong option shows incorrect label and marks correct option',
      (WidgetTester tester) async {
        final _Harness harness = await _pumpView(tester);
        harness.controller.operation('start', (test: _fixtureTest, userId: 'u-1'));
        await tester.pump();

        await _tapKey(tester, 'mt_option_1');
        await _tapKey(tester, 'btn_submit');

        expect(harness.controller.actions, contains('submit'));
        expect(find.byKey(const Key('mt_result_incorrect')), findsOneWidget);
        expect(find.byKey(const Key('mt_correct_0')), findsOneWidget);
      },
    );

    testWidgets(
      'CONTRACT-MV3: tapping another option after submit does not dispatch select or change selection',
      (WidgetTester tester) async {
        final _Harness harness = await _pumpView(tester);
        harness.controller.operation('start', (test: _fixtureTest, userId: 'u-1'));
        await tester.pump();

        await _tapKey(tester, 'mt_option_1');
        await _tapKey(tester, 'btn_submit');
        final int actionCountAfterSubmit = harness.controller.actions.length;

        await _tapKey(tester, 'mt_option_0');

        expect(harness.controller.actions.length, actionCountAfterSubmit);
        expect(harness.model.getSelectedOption()!.text, 'Buenas noches.');
      },
    );
  });

  group('CONTRACT-MV4', () {
    testWidgets(
      'CONTRACT-MV4: next button stays disabled until current answer is submitted',
      (WidgetTester tester) async {
        final _Harness harness = await _pumpView(tester);
        harness.controller.operation('start', (test: _fixtureTest, userId: 'u-1'));
        await tester.pump();

        expect(_isButtonEnabled(tester, 'btn_next'), isFalse);

        await _tapKey(tester, 'mt_option_0');
        await _tapKey(tester, 'btn_submit');

        expect(_isButtonEnabled(tester, 'btn_next'), isTrue);
      },
    );

    testWidgets(
      'CONTRACT-MV4: answering all questions and finishing shows passing summary',
      (WidgetTester tester) async {
        final _Harness harness = await _pumpView(tester);
        harness.controller.operation('start', (test: _fixtureTest, userId: 'u-1'));
        await tester.pump();

        await _completeAllCorrect(tester);

        expect(find.byKey(const Key('mt_summary')), findsOneWidget);
        expect(
          tester.widget<Text>(find.byKey(const Key('mt_final_score'))).data,
          'Score: 100%',
        );
        expect(
          tester.widget<Text>(find.byKey(const Key('mt_outcome'))).data,
          'Passed',
        );
        expect(
          tester.widget<Text>(find.byKey(const Key('mt_summary_passing'))).data,
          'Passing score: 50%',
        );
      },
    );

    testWidgets(
      'CONTRACT-MV4: tapping retake after finishing starts a fresh attempt at question 1',
      (WidgetTester tester) async {
        final _Harness harness = await _pumpView(tester);
        harness.controller.operation('start', (test: _fixtureTest, userId: 'u-1'));
        await tester.pump();

        await _completeAllCorrect(tester);
        await _tapKey(tester, 'btn_retake');

        expect(harness.controller.actions.last, 'start');
        expect(
          tester.widget<Text>(find.byKey(const Key('mt_counter'))).data,
          'Question 1 of 3',
        );
      },
    );
  });

  group('CONTRACT-TV1', () {
    testWidgets(
      'CONTRACT-TV1: setController and setModel throw UnsupportedError',
      (WidgetTester tester) async {
        final TestScoringModel model = TestScoringModel();
        final SpyTestScoringController controller = SpyTestScoringController();
        final TestScoringView view = TestScoringView(
          controller: controller,
          model: model,
          test: _fixtureTest,
          userIdProvider: () => 'u-1',
        );

        expect(
          () => view.setController(SpyTestScoringController()),
          throwsUnsupportedError,
        );
        expect(
          () => view.setModel(TestScoringModel()),
          throwsUnsupportedError,
        );
      },
    );
  });
}
