# Data Model

The app stores each inspection as an aggregate JSON file under app support storage:

```text
cts_hydraulic_cylinder/
  inspections/<inspection_id>/inspection.json
  inspections/<inspection_id>/photos/
  inspections/<inspection_id>/signatures/
  reports/
  exports/
  indexes/document_counter.json
  indexes/email_recipients.json
```

Core entities:

- `CylinderInspection`
- `EquipmentDetails`
- `VisualFinding`
- `MeasurementObservation`
- `FailureAnalysis`
- `InspectionPhoto`
- `PhotoPrompt`
- `RecommendedRepair`
- `PreventativeRecommendation`
- `ActionItem`
- `SignatureRecord`
- `EmailRecipient`

Writes are serialized in `InspectionRepository` and written atomically through a temporary file then rename.
