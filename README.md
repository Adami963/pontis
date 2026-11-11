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
