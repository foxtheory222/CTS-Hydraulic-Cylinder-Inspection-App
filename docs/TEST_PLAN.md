# Test Plan

## Automated

```bash
flutter analyze
flutter test
flutter test integration_test/cylinder_app_flow_test.dart -d emulator-5554
```

Coverage includes:

- Document numbering persistence and incrementing.
- Local save/load/edit/status persistence.
- Validation gates.
- Flagged findings and action items.
- Measurements and N/A handling.
- Repairs and preventative recommendations.
- Signatures and client skipped reason.
- PDF generation and text snapshot checks.
- Share/email state transitions.
- Duplicate/search behavior.
- Dashboard and signature widget rendering.
- Customer-facing text regression.
- Live sample PDF artifact generation.
- Full Android tablet flow through production app services.

## Manual Acceptance

Use `CTS_Tablet_API_36` or another Android tablet emulator. Verify app launch, landscape usability, sample inspection creation, PDF generation/opening, and Android share-sheet handoff. External email delivery depends on a configured mail client.
