import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scenario_driver.dart';

/// Opens the module test screen from the dashboard and waits until either the
/// intro title or the finished summary is visible.
Future<void> openModuleTest(WidgetTester tester) async {
  await tapKey(tester, const Key('nav_module_test'));
  const Key titleKey = Key('mt_title');
  const Key summaryKey = Key('mt_summary');
  await pumpUntil(
    tester,
    find.byWidgetPredicate(
      (Widget widget) => widget.key == titleKey || widget.key == summaryKey,
    ),
  );
}

/// Starts the module test from the intro view and waits for the question
/// counter.
Future<void> startModuleTest(WidgetTester tester) async {
  await tapKey(tester, const Key('btn_start'));
  await pumpUntil(tester, find.byKey(const Key('mt_counter')));
}

/// Starts a retake from the summary view and waits for the question counter.
Future<void> retakeModuleTest(WidgetTester tester) async {
  await tapKey(tester, const Key('btn_retake'));
  await pumpUntil(tester, find.byKey(const Key('mt_counter')));
}

/// Selects option [optionIndex], submits the answer, and waits for correctness
/// feedback.
Future<void> selectAndSubmit(WidgetTester tester, int optionIndex) async {
  await tapKey(tester, Key('mt_option_$optionIndex'));
  await pumpFrames(tester);
  await tapKey(tester, const Key('btn_submit'));
  const Key correctKey = Key('mt_result_correct');
  const Key incorrectKey = Key('mt_result_incorrect');
  await pumpUntil(
    tester,
    find.byWidgetPredicate(
      (Widget widget) => widget.key == correctKey || widget.key == incorrectKey,
    ),
  );
}

/// Advances from a submitted question to the next question.
Future<void> goToNextQuestion(WidgetTester tester) async {
  await tapKey(tester, const Key('btn_next'));
  await pumpFrames(tester);
}

/// Finishes the module test on the final question and waits for the summary
/// card.
Future<void> finishModuleTest(WidgetTester tester) async {
  await tapKey(tester, const Key('btn_finish'));
  await pumpUntil(tester, find.byKey(const Key('mt_summary')));
}

/// Answers all questions in sequence using [optionIndexes] and finishes the
/// module test.
Future<void> answerModuleTest(
  WidgetTester tester,
  List<int> optionIndexes,
) async {
  for (int i = 0; i < optionIndexes.length; i++) {
    await selectAndSubmit(tester, optionIndexes[i]);
    if (i < optionIndexes.length - 1) {
      await goToNextQuestion(tester);
    } else {
      await finishModuleTest(tester);
    }
  }
}
