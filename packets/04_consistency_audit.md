# PACKET 04: Three-Way Architectural Consistency Audit

### CRITICAL REQUIREMENTS ###
You are an expert software auditor operating on Fedora Linux in STRICT READ-ONLY AUDIT MODE.
Strictly adhere to the policies in AGENTS.md.
Do NOT write, edit, or delete any source code files (`*.dart`).
Do NOT modify `lib/src/contract/domain_contract.dart`.
Do NOT execute `git add` or `git commit`.
Only write the audit report file `reports/consistency_audit.md`.

Scope of this packet:
1. Ingest:
   - Forward UML: `reports/uml/pontis_domain_model.puml`
   - Reverse-Engineered UML: `reports/uml/pontis_model_reverse.puml`
   - Unified Diff: `reports/uml/model_diff.patch`
   - Source Code: `lib/src/model/`
   - Contract: `lib/src/contract/domain_contract.dart`
2. Perform a comprehensive three-way consistency audit:
   - Signatures: Do class names, constructors, attributes, method names, parameter types, and return types match `reports/uml/pontis_domain_model.puml`?
   - Inheritance: Do all 7 stateful model classes extend `AbstractModel`, all 3 study class subclasses extend `StudyClass`, and `VoskRecognizer`/`WhisperRecognizer` implement `SpeechRecognizer`?
   - Exceptions: Does every operation with `<<throws X>>` in `reports/uml/pontis_domain_model.puml` have a matching `/// Throws [X] if ...` doc comment in `lib/src/model/`?
   - Contract adherence: Are domain types from `lib/src/contract/domain_contract.dart` used without redefinition, and is `lib/src/model/` 100% pure Dart (zero `dart:ui` or `package:flutter` imports)?
3. Output the findings to `reports/consistency_audit.md`.
### CRITICAL REQUIREMENTS ###

## Step 1: Structural Verification
Inspect `lib/src/model/` and compare all classes against `reports/uml/pontis_domain_model.puml`.
Record any missing or extra classes across all 8 model subpackages:
- `curriculum/`
- `flashcard/`
- `fillinblank/`
- `pronunciation/`
- `test/`
- `auth/`
- `onboarding/`
- `progress/`

## Step 2: Signature & Exception Audit
For every public class and method in `lib/src/model/`:
1. Check if the class inheritance/realization, constructor, method name, parameter types, and return type match `reports/uml/pontis_domain_model.puml`.
2. Check if the method doc comment contains `/// Throws [ExceptionClass] if ...` whenever the forward UML operation declares `<<throws ExceptionClass>>`.
3. Verify that every method body contains `throw UnimplementedError(...)` and no premature business logic.

## Step 3: Produce Consistency Audit Report
Generate `reports/consistency_audit.md` using this exact structure:

````markdown
# Architectural Consistency Audit Report

## 1. Executive Summary
- Total Classes Audited: [Count]
- Total Methods Audited: [Count]
- Consistency Status: [PASSED / ACTION REQUIRED]

## 2. Discrepancy Matrix
| Class | Member / Method | UML Expected | Code Actual | Discrepancy Type | Severity |
|---|---|---|---|---|---|
| (None or list mismatches) |

## 3. Exception Tagging Verification
| Class | Operation | UML Throws | Doc Comment Throws Status |
|---|---|---|---|

## 4. Recommended Remediations
(List specific, minimal edits needed to align code with UML, or state "None - fully aligned".)


## Step 4: Completion Notification

Report: "CONSISTENCY AUDIT COMPLETED: Please inspect reports/consistency_audit.md in VS Code."

### CRITICAL REQUIREMENTS

Do NOT modify any Dart files.
Do NOT run git commit.
Pause execution and wait for human review.

### CRITICAL REQUIREMENTS

