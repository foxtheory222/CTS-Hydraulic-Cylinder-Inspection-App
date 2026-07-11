import 'dart:io';

import 'package:cts_hydraulic_cylinder_inspection_app/data/models/cylinder_inspection.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/data/repositories/inspection_repository.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/services/inspection_validation_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/inspection_test_utils.dart';

void main() {
  late Directory root;
  late InspectionRepository repository;
  late InspectionValidationService validator;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('validation_');
    repository = InspectionRepository(rootDirectory: root, clock: fixedNow);
    await repository.initialize();
    validator = InspectionValidationService();
  });

  test(
    'blocks completion when required header and equipment fields are missing',
    () async {
      final inspection = await repository.createInspection();
      final result = validator.validateForCompletion(inspection);

      expect(result.canComplete, isFalse);
      expect(result.messages, contains('Client / Customer is required.'));
      expect(result.messages, contains('Bore Size is required.'));
    },
  );

  test(
    'requires failure analysis, conclusion, technician signature, and client skip reason',
    () async {
      final inspection = await repository.createInspection();
      applyCompleteFixture(inspection);

      final result = validator.validateForCompletion(inspection);

      expect(result.canComplete, isFalse);
      expect(result.messages, contains('Technician signature is required.'));
      expect(
        result.messages,
        contains('Client signature or skipped reason is required.'),
      );
    },
  );

  test('requires an explicit result for every measurement', () async {
    final inspection = await repository.createInspection();
    applyCompleteFixture(inspection);

    final result = validator.validateForCompletion(inspection);

    expect(
      result.messages,
      contains(
        '${inspection.measurements.first.itemLabel} must be measured or marked N/A.',
      ),
    );

    for (final measurement in inspection.measurements) {
      measurement.result = MeasurementResult.notApplicable;
      measurement.isNA = true;
      measurement.isNotMeasured = true;
    }
    final explicitlySkipped = validator.validateForCompletion(inspection);
    expect(
      explicitlySkipped.messages.where(
        (message) => message.contains('must be measured or marked N/A.'),
      ),
      isEmpty,
    );
  });

  test('rejects a blank client signature record', () async {
    final inspection = await createCompleteInspection(repository);
    inspection.signatures.removeWhere(
      (signature) => signature.type == SignatureType.client,
    );
    inspection.signatures.add(
      SignatureRecord(
        inspectionId: inspection.id,
        type: SignatureType.client,
        printedName: '',
        signatureFilePath: '',
      ),
    );

    final result = validator.validateForCompletion(inspection);

    expect(result.canComplete, isFalse);
    expect(
      result.messages,
      contains('Client signature or skipped reason is required.'),
    );
  });

  test(
    'flagged findings require a comment, photo, and critical acknowledgement',
    () async {
      final inspection = await repository.createInspection();
      applyCompleteFixture(inspection, includeCritical: false);
      final finding = inspection.visualFindings.first;
      finding.conditionRating = ConditionRating.critical;
      finding.comment = '';
      inspection.criticalAcknowledged = false;

      final result = validator.validateForCompletion(inspection);

      expect(result.canComplete, isFalse);
      expect(
        result.messages,
        contains('${finding.itemLabel} requires a comment.'),
      );
      expect(
        result.messages,
        contains('${finding.itemLabel} requires a photo.'),
      );
      expect(
        result.messages,
        contains('Critical / Out of Service acknowledgement is required.'),
      );
      expect(result.criticalCount, 1);
    },
  );

  test('complete inspection with client skipped reason can complete', () async {
    final inspection = await createCompleteInspection(
      repository,
      clientSigned: false,
    );
    final result = validator.validateForCompletion(inspection);

    expect(result.canComplete, isTrue);
    expect(result.photoCount, greaterThan(0));
    expect(result.repairCount, greaterThan(0));
  });
}
