#!/usr/bin/env bash
# MVC boundary guard (Phase 6). Corrected from the guide's version:
#  - checks dart:ui as well as package:flutter*, on import/export lines only
#  - catches mutator calls on ANY receiver (?. , casts, local variables)
#  - fails loudly if a target directory is missing
# Optional arg: project root (used by the self-test). Defaults to the repo root.
set -euo pipefail
ROOT="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
CTRL="$ROOT/lib/src/controller"
VIEW="$ROOT/lib/src/view"

for d in "$CTRL" "$VIEW"; do
  [ -d "$d" ] || { echo "MVC GUARD ERROR: missing directory $d"; exit 1; }
done

echo "Verifying MVC boundary compliance..."

# Guard 1: controllers are pure Dart (no Flutter, no dart:ui).
if grep -rnE --include='*.dart' \
   "^[[:space:]]*(import|export)[[:space:]]+['\"](package:flutter|dart:ui)" "$CTRL"; then
  echo "MVC VIOLATION: Controllers must not import package:flutter* or dart:ui!"
  exit 1
fi

# Guard 2: views never call a model mutator directly, on any receiver.
MUTATORS="flipCard|rateCard|rateCurrentCard|loadCards|shuffleCards|nextCard|placeTile|removeTile|submit|reset|loadExercise|startRecording|stopRecording|stopAndEvaluate|evaluateSpeech|startTest|selectAnswer|nextQuestion|finishTest|signIn|signOut|setTargetLanguage|deleteAccount|recordCompletion|syncOffline|signUp|resetPassword|requestAccountDeletion|cancelAccountDeletion|confirmAccountDeletion|nextStep|previousStep|selectLanguage|setExperienceLevel|completeOnboarding|loadProgress|recordClassProgress|recordTestAttempt|syncPendingProgress|enqueue|flushQueue|placeInFirstEmptySlot|loadPhraseSet|nextPhrase|skipPhrase|selectOption|submitCurrentAnswer|purgeUserData|discardUserItems"
if grep -rnE --include='*.dart' "\.($MUTATORS)[[:space:]]*\(" "$VIEW"; then
  echo "MVC VIOLATION: View directly calls a Model mutator! Dispatch through controller.operation() instead."
  exit 1
fi

echo "GUARD PASSED: MVC architectural boundaries strictly honored."
