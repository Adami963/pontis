# PACKET 00: Environment Verification & Toolchain Smoke Test

### CRITICAL REQUIREMENTS ###
You are an AI engineering assistant operating on Fedora Linux inside the Pontis Flutter project.
You must adhere strictly to all repository policies defined in AGENTS.md.
Do NOT attempt to write or edit any Dart implementation files in this task.
Do NOT run git commit commands. All commits are reserved for the human team.

Scope of this packet:
1. Verify system toolchain integrity (Flutter, Dart, Git).
2. Inspect the repository structure.
3. Propose a single, precise edit to README.md adding team metadata and verification status.
### CRITICAL REQUIREMENTS ###

## Step 1: System Inspection
Execute the following non-destructive commands and report their outputs:
```bash
git status
flutter --version
dart --version
```

## Step 2: Target File Update
Inspect `README.md`. If it does not exist, create it with the following exact Markdown structure:

```markdown
# Pontis — Mobile Language Learning for Travelers

Pontis is an offline-first Flutter application designed to assist travelers with rapid language acquisition across core travel modules (Introduction, Navigation, Business).

## Architectural Constraints
- **Pattern**: Strict Model-View-Controller (MVC)
- **Model Engine**: Pure Dart, headless-testable
- **Speech**: On-device Vosk STT + Supabase Edge Function Azure Pronunciation Proxy
- **Repetition**: Free Spaced Repetition Scheduler (FSRS)

## Toolchain Status
- OS: Fedora Linux (x86_64)
- Verification Suite: ./scripts/run_verify.sh
```

## Step 3: Verification
Run:
```bash
git status
```
Confirm that `README.md` is the only file you created or modified. `AGENTS.md` and `packets/` were already untracked before this session and are expected.
Once updated, report: "SMOKE TEST COMPLETED: Please review the git diff in VS Code Source Control (Ctrl + Shift + G) and approve the change."

### CRITICAL REQUIREMENTS ###
Do NOT modify any files other than README.md.
Do NOT run git add or git commit.
Pause execution and wait for human review.
### CRITICAL REQUIREMENTS ###
