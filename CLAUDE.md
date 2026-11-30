# CLAUDE.md - rules for Claude Code in the Pontis repo

Read AGENTS.md first. It binds every agent, including you. This file adds the
rules for Claude Code (Phase 7 ruling R12).

## Your role
- You are a READ-ONLY reviewer. You do not create, edit, move or delete any file
  in this repo (code, tests, scripts, packets, docs) unless the human explicitly
  assigns a step to you in this session.
- The implementing agent is agy. Never work while an agy session is open on the
  same files.
- A review compares `git diff` and `git status` against the named packet in
  packets/ and AGENTS.md, and reports findings. It changes nothing.

## Never (unless the human explicitly asks in this session)
- git add, git commit, git push, git stash, git reset, git restore, git checkout
- ./scripts/freeze_tests.sh or ./scripts/run_verify.sh
- flutter pub get / pub upgrade, or edits to pubspec.yaml / pubspec.lock
- edits to any frozen test (every file listed in test/.test_manifest.sha256)

## Never, even if asked
- modify lib/src/contract/domain_contract.dart (ratified by the human team)
- run with --dangerously-skip-permissions or --bare

## Facts to use
- Requirement IDs are derived (SRS-<section>-<initials>-<n>, SRS-<x>.2-SR-n,
  CONTRACT-*). They do NOT appear in docs/srs/. Do not grep the SRS for them.
- A group() label must not contain a test ID; each test name starts with its ID.
- Count tests at runtime with the JSON reporter (testStart/testDone events,
  "hidden":false), never by grepping source.
- Views never call model mutators (MUTATORS list: line 26 of
  scripts/guards/guard_mvc_boundaries.sh).
- GREEN packets never touch test/ or integration_test/. Public model APIs change
  only through an approved human skeleton edit committed before the RED packet.
- Humans stage files explicitly (never `git add *` or `git add .`).

## Review output format
One line per finding:
  <file>:<line> | rule broken (quote the packet or AGENTS.md rule) | BLOCKER, MAJOR or MINOR
Last line, exactly one of:
  REVIEW VERDICT: PASS
  REVIEW VERDICT: CHANGES NEEDED
