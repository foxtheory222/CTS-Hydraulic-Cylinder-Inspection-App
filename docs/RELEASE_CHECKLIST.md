# Release Checklist

- [ ] `flutter pub get`
- [ ] `dart format .`
- [ ] `flutter analyze`
- [ ] `flutter test`
- [ ] `flutter test integration_test/cylinder_app_flow_test.dart -d emulator-5554`
- [ ] `flutter build apk --debug`
- [ ] `flutter build apk --release`
- [ ] Install on Android tablet emulator.
- [ ] Confirm app launches.
- [ ] Confirm dashboard/search/duplicate.
- [ ] Confirm local persistence after app restart.
- [ ] Generate and open a real PDF.
- [ ] Verify Android share/email handoff.
- [ ] Confirm no unsupported customer-facing wording.
