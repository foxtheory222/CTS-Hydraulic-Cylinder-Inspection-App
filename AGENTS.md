# CTS Hydraulic Cylinder Inspection App Agent Guide

## Product Goal

Build and maintain a complete MVP Android tablet app for hydraulic cylinder inspection and failure analysis. The app must feel like a finished field tool: offline, local-first, searchable, persistent, PDF-capable, and shareable through Android native share/email.

This app is dedicated to hydraulic cylinder inspection only. Do not add a regular fluid power inspection type or a multi-inspection-type selector.

## Sub-Agent Workflow

Use focused workstreams when the work is broad:

- Product Compliance: map requirements to UI, storage, PDF/share, and tests.
- Flutter Architecture: service boundaries, local persistence, navigation, Android setup.
- UI/Form: dashboard and fixed cylinder workflow.
- Photo/Signature: camera/gallery, captions, delete, signature blocks.
- PDF/Email: PDF generation, FileProvider, share/email handoff.
- QA/Test: unit, widget, regression, integration, emulator acceptance.

Keep write scopes separated when using parallel workers and never revert changes made by another worker.

## Testing Loop

Use test-fix-test. For feature logic, write or update tests first when practical, run the failing test, implement, then rerun.

Required verification:

```bash
flutter pub get
dart format .
flutter analyze
flutter test
flutter test integration_test/cylinder_app_flow_test.dart -d emulator-5554
flutter build apk --debug
flutter build apk --release
```

## Emulator Tests

Create or launch a tablet AVD:

```bash
$ANDROID_HOME/cmdline-tools/latest/bin/avdmanager create avd --force --name CTS_Tablet_API_36 --package 'system-images;android-36;google_apis_playstore;arm64-v8a' --device pixel_tablet
$ANDROID_HOME/emulator/emulator -avd CTS_Tablet_API_36 -wipe-data -no-snapshot -no-audio -no-boot-anim -gpu swiftshader_indirect
adb -s emulator-5554 shell settings put system accelerometer_rotation 0
adb -s emulator-5554 shell settings put system user_rotation 1
flutter test integration_test/cylinder_app_flow_test.dart -d emulator-5554
```

## Definition of Done

- App launches on Android tablet emulator.
- Dashboard, search, create, save/load, edit, duplicate, and statuses work.
- Required sections persist locally after restart.
- Photos and signatures persist as local files.
- Completion validation blocks missing data.
- Critical / Out of Service acknowledgement is required when needed.
- Client signature or skipped reason is required.
- PDF generation produces a real non-zero PDF with required content.
- Android native share/email handoff does not crash.
- No customer-facing unsupported or internal wording is visible.
- `flutter analyze`, `flutter test`, integration test, and APK builds pass.
