import 'package:uuid/uuid.dart';

import '../core/constants.dart';
import '../data/models/cylinder_inspection.dart';

class InspectionDefaultsService {
  InspectionDefaultsService({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  CylinderInspection create({
    required String id,
    required String documentNumber,
  }) {
    final now = _clock();
    final inspection = CylinderInspection(
      id: id,
      documentNumber: documentNumber,
      createdAt: now,
      updatedAt: now,
      inspectionDateTime: now,
    );
    applyDefaults(inspection);
    return inspection;
  }

  void applyDefaults(CylinderInspection inspection) {
    if (inspection.visualFindings.isEmpty) {
      inspection.visualFindings = _visualFindings(inspection.id);
    }
    if (inspection.measurements.isEmpty) {
      inspection.measurements = _measurements(inspection.id);
    }
    if (inspection.photoPrompts.isEmpty) {
      inspection.photoPrompts = photoPromptLabels.entries
          .map(
            (entry) => PhotoPrompt(
              inspectionId: inspection.id,
              itemKey: entry.key,
              label: entry.value,
            ),
          )
          .toList();
    }
    if (inspection.recommendedRepairs.isEmpty) {
      inspection.recommendedRepairs = standardRepairRecommendations
          .map(
            (repair) => RecommendedRepair(
              id: const Uuid().v4(),
              inspectionId: inspection.id,
              repairType: repair,
              createdAt: _clock(),
            ),
          )
          .toList();
    }
    if (inspection.preventativeRecommendations.isEmpty) {
      inspection.preventativeRecommendations =
          standardPreventativeRecommendations
              .map(
                (text) => PreventativeRecommendation(
                  id: const Uuid().v4(),
                  inspectionId: inspection.id,
                  text: text,
                  isStandard: true,
                  isIncluded: true,
                  createdAt: _clock(),
                ),
              )
              .toList();
    }
  }

  List<VisualFinding> _visualFindings(String inspectionId) {
    const external = {
      'hydraulic_oil_leakage': 'Presence of hydraulic oil leakage',
      'cylinder_barrel': 'Condition of cylinder barrel',
      'chrome_rod_surface': 'Condition of chrome rod surface',
      'mounting_points': 'Condition of mounting points',
      'corrosion_or_contamination': 'Presence of corrosion or contamination',
    };
    const internal = {
      'piston_seal_condition': 'Piston seal condition',
      'rod_seal_condition': 'Rod seal condition',
      'wear_ring_condition': 'Wear ring condition',
      'barrel_internal_scoring': 'Barrel internal scoring',
      'piston_condition': 'Piston condition',
      'rod_straightness_condition': 'Rod straightness condition',
    };
    return [
      ...external.entries.map(
        (entry) => VisualFinding(
          inspectionId: inspectionId,
          category: 'External',
          itemKey: entry.key,
          itemLabel: entry.value,
          createdAt: _clock(),
          updatedAt: _clock(),
        ),
      ),
      ...internal.entries.map(
        (entry) => VisualFinding(
          inspectionId: inspectionId,
          category: 'Internal',
          itemKey: entry.key,
          itemLabel: entry.value,
          createdAt: _clock(),
          updatedAt: _clock(),
        ),
      ),
    ];
  }

  List<MeasurementObservation> _measurements(String inspectionId) {
    const items = {
      'rod_diameter': 'Rod Diameter',
      'barrel_id': 'Barrel I.D.',
      'rod_straightness': 'Rod Straightness',
      'chrome_thickness': 'Chrome Thickness',
      'seal_groove_wear': 'Seal Groove Wear',
    };
    return items.entries
        .map(
          (entry) => MeasurementObservation(
            inspectionId: inspectionId,
            itemKey: entry.key,
            itemLabel: entry.value,
            unit: entry.key == 'chrome_thickness' ? 'um' : 'mm',
          ),
        )
        .toList();
  }
}
