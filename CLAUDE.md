# CLAUDE.md

Guidance for Claude Code when working in this repository.

## Read this first
The authoritative working rules, architecture direction, and Definition of Done live in **[AGENTS.md](AGENTS.md)**. Follow it. Product/UI/data specs are under [`docs/`](docs/).

## Non-negotiable invariant
This is an **offline-only, local-only** Android tablet app. **No** cloud, login, GPS, network calls, or API keys in any V1 workflow. Local I/O (`path_provider`, `image_picker`, `archive`, `printing`/`pdf`, `share_plus`, `open_filex`) is expected; remote I/O is not.

## Stack
Flutter (stable) · Dart `^3.11` · local file storage (`path_provider` + `archive`) · `pdf` for reports · `signature` + `image_picker` for field capture · `share_plus`/`open_filex` for Android handoff. This app is dedicated to hydraulic cylinder inspection only — do not add a multi-inspection-type selector.

## Commands
```
flutter pub get
dart format .
flutter analyze
flutter test
flutter test --coverage
flutter test integration_test/cylinder_app_flow_test.dart   # needs a tablet emulator
flutter build apk --debug
flutter build apk --release
```

## Workflow expectations
- Small, reviewable changes. Write the smallest test first, then implement (see AGENTS.md).
- No TODOs, placeholders, dead flows, or untested paths in committed code.
- Keep `docs/` aligned with code. Preserve document numbers permanently.

## Claude Code helpers in this repo
- `/release-check` — run the quality gate and report against the Definition of Done.
- `/run-tablet-acceptance` — boot a landscape tablet emulator and run the integration acceptance suite.
- Subagents: `offline-first-reviewer` (guards the offline invariant), `tablet-field-ux-reviewer` (landscape/field usability). This app has no SQLite database, so the local-data-migration reviewer isn't installed here.
- Hooks auto-run `dart format` on save, block TODO markers / generated-file edits, and block any edit that would add a network/cloud/GPS dependency (the offline invariant).
