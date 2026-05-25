# CTS Hydraulic Cylinder Inspection App

Offline-first Flutter Android tablet app for CTS hydraulic cylinder inspection and failure analysis.

This is a dedicated cylinder inspection app. It does not include other inspection types, login, cloud sync, GPS, or direct SMTP.

## What It Does

- Create, save, edit, search, and duplicate hydraulic cylinder inspections.
- Persist all inspection data locally as JSON plus local photo/signature/PDF files.
- Capture section photos through camera/gallery in production.
- Capture technician and client signatures.
- Validate completion requirements before marking an inspection Complete.
- Generate a PDF titled `CTS Hydraulic Cylinder Inspection Report with Failure Analysis`.
- Hand generated PDFs to Android native share/email.
- Export an individual inspection ZIP with JSON, photos, signatures, and generated PDF.

## Commands

```bash
flutter pub get
dart format .
flutter analyze
flutter test
flutter test integration_test/cylinder_app_flow_test.dart -d emulator-5554
flutter build apk --debug
flutter build apk --release
```

## Android Tablet Emulator

```bash
flutter emulators
flutter emulators --launch CTS_Tablet_API_36
adb -s emulator-5554 shell settings put system accelerometer_rotation 0
adb -s emulator-5554 shell settings put system user_rotation 1
```

Debug APK:

`build/app/outputs/flutter-apk/app-debug.apk`

Release APK:

`build/app/outputs/flutter-apk/app-release.apk`

Generated sample report:

`build/live_acceptance_data/reports/CTS_Hydraulic_Cylinder_Inspection_Report_20260523-0001_Combined_Technical_Services_QA_CYL-QA-001.pdf`
