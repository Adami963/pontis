# Packet 14f: OnboardingView (Component 5, View)

## CRITICAL REQUIREMENTS (read first, obey throughout)
1. You MAY create/modify ONLY these 3 files:
   - lib/src/view/onboarding_view.dart              (replace the stub)
   - lib/main_onboarding_demo.dart                  (new)
   - test/widget/onboarding_view_smoke_test.dart    (new)
   Do NOT touch any other file (no other lib/ or test/ file, nothing in scripts/, packages/, docs/, pubspec.yaml, lib/main.dart, lib/main_auth_demo.dart).
2. Do NOT run: git add, git commit, git stash, git checkout, ./scripts/freeze_tests.sh, ./scripts/run_verify.sh, flutter pub upgrade, or anything that changes dependencies.
   You MAY run: flutter analyze, flutter test test/widget/onboarding_view_smoke_test.dart, bash scripts/guards/guard_mvc_boundaries.sh.
3. Do NOT change any model, controller, contract, or mvc_framework API. The view may only READ these model getters:
   getCurrentStep(), getPreferences(), getSupportedLanguageCodes(), isCompleted().
4. The view must NEVER call a model mutator. The ONLY call to `operation(` in the view file is inside `_dispatch`.
   The MVC guard rejects any `.<name>(` call in lib/src/view for: .nextStep( .previousStep( .selectLanguage( .setExperienceLevel(
   .completeOnboarding( .reset( .submit( (and the other guarded names). Do not name helpers after mutators. No Form/FormState.
5. Do NOT use Radio, RadioListTile, or RadioGroup (groupValue/onChanged are deprecated on this Flutter version and fail analyze).
   Use ListTile with a leading Icon (Icons.radio_button_checked / Icons.radio_button_unchecked) and `selected:`.
6. No try/catch in the view. Invalid actions are prevented by disabling buttons (onPressed: null).
7. Step 0 trace check is mandatory; stop on a clear contradiction.

## Context (verified against the real code)
- Pattern to copy exactly: lib/src/view/auth_session_view.dart and lib/src/view/flashcard_view.dart
  (`import 'package:flutter/material.dart' hide View;`, StatefulWidget implements View, typed constructor injection,
  setController/setModel throw UnsupportedError with "OnboardingView: the controller/model is injected via the constructor.",
  the State implements ModelListener: addModelListener in initState, re-subscribe in didUpdateWidget if the model changed,
  removeModelListener in dispose, modelChanged -> `if (mounted) setState(() {});`, single `_dispatch(String action, [Object? payload])`).
- Smoke-test pattern to copy: test/widget/auth_session_view_smoke_test.dart (spy controller records action then calls super; `_enabled` helper via ButtonStyleButton.onPressed).
- Controller: `OnboardingController()` (no-arg), lib/src/controller/onboarding_controller.dart. Actions (frozen, synchronous):
  'next', 'back', 'selectLanguage' (String code), 'setExperience' (String level), 'complete'. Errors propagate.
- Model: `OnboardingModel(OnboardingFlow flow, UserPreferences preferences, {Set<String> supportedLanguageCodes = const {'es','fr','de'}})`
  in lib/src/model/onboarding/onboarding_model.dart; `OnboardingFlow({int currentStep = 0, int stepCount = 3})` in onboarding_flow.dart.
  Steps: 0 language (required), 1 experience survey (optional), 2 curriculum introduction. Levels: 'complete_beginner', 'some_prior_exposure'.
  Unset preference = ''. nextStep at step 0 without a language throws StateError; completeOnboarding throws unless at step 2 with a language.
  After completion every mutator is a no-op. Each mutator notifies once with message = mutator name.
- UserPreferences is in lib/src/contract/domain_contract.dart; read its constructor before using it.

## Step 0: trace check (read-only)
The SRS does NOT contain these ID strings. IDs are derived: SRS-3.2.5.3-<initials of a bold requirement heading in 3.2.5.3>-<bullet number>;
SRS-3.2.5.2-SR-n is the n-th Stimulus/Response pair in 3.2.5.2. TLS = Post-Signup Target Language Selection & Experience Survey
(TLS-1 language required, TLS-2 optional experience prompt); CSI = Curriculum Structure Introduction; SR-3 = new user completes
registration -> language, optional survey, structure introduction. These IDs are already frozen in
test/unit/model/onboarding/onboarding_model_test.dart. Do NOT grep the SRS for the ID strings. Read
docs/srs/SRS_Project_Description.md lines 765-800 and confirm each behavior below. Only on a clear contradiction, STOP and report.

## Requirement trace (test name must START with the SRS ID shown)
| Test | Name prefix | Behavior | Trace |
|---|---|---|---|
| T01 | SRS-3.2.5.3-TLS-1 | Initial: "Step 1 of 3"; Spanish/French/German tiles; Next and Back disabled | TLS-1, SR-3 |
| T02 | SRS-3.2.5.3-TLS-1 | Tapping Spanish dispatches 'selectLanguage' -> preference 'es'; Next enabled | TLS-1 |
| T03 | SRS-3.2.5.3-TLS-1 | Select + Next -> "Step 2 of 3"; both experience tiles shown; Back enabled | TLS-1, SR-3 |
| T04 | SRS-3.2.5.3-TLS-2 | At step 2 of 3, Next is enabled with no experience chosen; tapping it -> "Step 3 of 3" | TLS-2 |
| T05 | SRS-3.2.5.3-TLS-2 | Tapping Some Prior Exposure dispatches 'setExperience' -> preference 'some_prior_exposure' | TLS-2 |
| T06 | SRS-3.2.5.3-CSI-1 | Step 3 of 3 shows the curriculum introduction (Introduction, Navigation, Business, Module Test); Finish enabled; Next absent | CSI-1 |
| T07 | SRS-3.2.5.2-SR-3  | Back from step 3 -> step 2, Back again -> step 1 with 'es' still selected | SR-3 |
| T08 | SRS-3.2.5.2-SR-3  | Finish dispatches 'complete' -> isCompleted() true; completion text shown | SR-3, CSI-1 |

## Step 1: lib/src/view/onboarding_view.dart (replace the stub entirely)
- `class OnboardingView extends StatefulWidget implements View` with
  `const OnboardingView({super.key, required OnboardingController controller, required OnboardingModel model})`,
  `OnboardingController getController()`, `OnboardingModel getModel()`, setController/setModel throwing UnsupportedError.
- Class doc comment: MVC View for SRS 3.2.5 post-signup onboarding (TLS-1, TLS-2, CSI-1); State is the ModelListener; all input via OnboardingController.operation.
- Private constants in the State (or file-private): `_stepCount = 3`;
  `_languageNames = {'es': 'Spanish', 'fr': 'French', 'de': 'German'}` (unknown code displays as the code itself; provisional, open issue #14);
  `_experienceOptions` = ordered list of ('complete_beginner', 'Complete Beginner'), ('some_prior_exposure', 'Some Prior Exposure').
- Derived values in build(): step = getCurrentStep(); prefs = getPreferences(); hasLanguage = prefs.selectedLanguageCode.isNotEmpty;
  codes = getSupportedLanguageCodes().toList()..sort().
- Scaffold, AppBar title 'Welcome to Pontis'. Body: centered, padded, max width ~480, scrollable Column:
  - If isCompleted(): only `Text('Onboarding complete', key: Key('onboarding_complete'))`; no step content, no buttons.
  - Else:
    - `Text('Step ${step + 1} of $_stepCount', key: Key('onboarding_step'))`
    - step 0: heading 'Choose your target language'; one ListTile per code with key 'lang_<code>', title = display name,
      selected = (code == prefs.selectedLanguageCode), leading checked/unchecked icon, onTap dispatches ('selectLanguage', code).
    - step 1: heading 'How much experience do you have?' and Text '(optional)'; one ListTile per option with key 'exp_<value>',
      title = label, selected = (value == prefs.experienceLevel), leading checked/unchecked icon, onTap dispatches ('setExperience', value).
    - step 2: heading 'How your crash course works'; a Column with key 'onboarding_curriculum_intro' containing these Texts:
      'Introduction module', 'Navigation module', 'Business module', 'Each module ends with a Module Test.'
    - Button row:
      - TextButton key 'btn_back' 'Back': enabled iff step > 0; dispatches 'back'.
      - If step < 2: ElevatedButton key 'btn_next' 'Next': enabled iff (step != 0 || hasLanguage); dispatches 'next'.
      - If step == 2: ElevatedButton key 'btn_finish' 'Finish': enabled iff hasLanguage; dispatches 'complete'.

## Step 2: lib/main_onboarding_demo.dart
- Doc comment: TEMPORARY Component 5 demo entry; run with `flutter run -d linux -t lib/main_onboarding_demo.dart`; removed in packet 14g.
- main(): build `OnboardingModel(OnboardingFlow(), <UserPreferences with both fields ''>)`,
  `final OnboardingController controller = OnboardingController()..setModel(model);`,
  `final OnboardingView view = OnboardingView(controller: controller, model: model);` `controller.setView(view);`
  `runApp(MaterialApp(title: 'Pontis (onboarding demo)', home: view));` Explicit types like lib/main.dart.

## Step 3: test/widget/onboarding_view_smoke_test.dart (exactly 8 testWidgets, T01-T08)
- `SpyOnboardingController extends OnboardingController` recording actions then calling super.
- Harness `_pumpView(tester)`: model = OnboardingModel(OnboardingFlow(), UserPreferences with both fields ''), spy controller (setModel),
  pump `MaterialApp(home: OnboardingView(controller: ..., model: ...))`, return a record (model, controller).
- Helpers: `_enabled(tester, key)` via `tester.widget<ButtonStyleButton>(find.byKey(Key(key))).onPressed != null`;
  `_tap(tester, key)` taps then `await tester.pump();`. Never use pumpAndSettle.
- T01: text 'Step 1 of 3'; texts 'Spanish', 'French', 'German' found; btn_next and btn_back disabled; btn_finish absent.
- T02: tap lang_es -> actions == ['selectLanguage']; model.getPreferences().selectedLanguageCode == 'es'; btn_next enabled.
- T03: tap lang_es, tap btn_next -> 'Step 2 of 3'; exp_complete_beginner and exp_some_prior_exposure found; btn_back enabled.
- T04: reach step 2 of 3 without choosing experience -> btn_next enabled; tap -> 'Step 3 of 3';
  model.getPreferences().experienceLevel == ''.
- T05: reach step 2 of 3, tap exp_some_prior_exposure -> last action 'setExperience'; experienceLevel == 'some_prior_exposure'.
- T06: reach step 3 of 3 -> onboarding_curriculum_intro found; texts 'Introduction module', 'Navigation module', 'Business module',
  'Each module ends with a Module Test.' found; btn_finish enabled; btn_next absent.
- T07: reach step 3 of 3, tap btn_back -> 'Step 2 of 3'; tap btn_back -> 'Step 1 of 3'; selectedLanguageCode still 'es'; btn_next enabled.
- T08: reach step 3 of 3, tap btn_finish -> controller.actions.last == 'complete'; model.isCompleted() true; onboarding_complete found;
  onboarding_step absent.

## Verification (run these yourself; fix only the 3 allowed files)
1. `flutter analyze` -> No issues found.
2. `flutter test test/widget/onboarding_view_smoke_test.dart` -> All tests passed (8).
3. `bash scripts/guards/guard_mvc_boundaries.sh` -> passes.
4. `grep -c "operation(" lib/src/view/onboarding_view.dart` -> 1.
5. `git status --short` -> exactly ` M lib/src/view/onboarding_view.dart`, `?? lib/main_onboarding_demo.dart`,
   `?? test/widget/onboarding_view_smoke_test.dart` (plus `?? packets/14f_onboarding_view.md`).

## Report (final message, one block)
`14f REPORT: step0=<ok|MISMATCH:...> analyze=<result> tests=<passed>/<total> guard=<pass|fail> operation_calls=<n> files=<list>`

## CRITICAL REQUIREMENTS (repeat)
Only the 3 listed files. No git writes, no freeze, no run_verify. No model/controller/contract API changes.
No mutator calls, no Form, no Radio widgets, no try/catch; `operation(` only in _dispatch. Stop on a clear trace contradiction.
