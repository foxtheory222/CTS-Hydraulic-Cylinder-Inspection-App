import 'dart:io';

import 'package:cts_hydraulic_cylinder_inspection_app/data/models/cylinder_inspection.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/data/repositories/inspection_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/inspection_test_utils.dart';

void main() {
  late Directory root;
  late InspectionRepository repository;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('inspection_repo_');
    repository = InspectionRepository(rootDirectory: root, clock: fixedNow);
    await repository.initialize();
  });

  test(
    'creates, saves, reloads, edits, and persists generated PDF path',
    () async {
      final inspection = await createCompleteInspection(repository);
      final completed = await repository.markComplete(inspection.id);
      final pdfPath = '${root.path}/reports/sample.pdf';

      await repository.recordGeneratedPdfPath(completed.id, pdfPath);

      final restarted = InspectionRepository(
        rootDirectory: root,
        clock: fixedNow,
      );
      await restarted.initialize();
      final reloaded = await restarted.getInspection(inspection.id);

      expect(reloaded!.clientName, 'Combined Technical Services QA');
      expect(reloaded.generatedPdfPath, pdfPath);
      expect(reloaded.status, InspectionStatus.complete);
      expect(reloaded.photos, isNotEmpty);
      expect(reloaded.signatures, hasLength(2));

      reloaded.status = InspectionStatus.emailed;
      reloaded.emailedAt = fixedNow();
      await restarted.saveInspection(reloaded, preserveEmailedState: true);
      reloaded.conclusionExplanation = 'Updated repair scope after review.';
      await restarted.saveInspection(reloaded);
      final edited = await restarted.getInspection(inspection.id);

      expect(edited!.status, InspectionStatus.draft);
      expect(edited.completedAt, isNull);
      expect(edited.emailedAt, isNull);
      expect(edited.generatedPdfPath, isNull);
    },
  );

  test('flushes queued field saves before a dashboard reload', () async {
    final inspection = await repository.createInspection();
    inspection.clientName = 'First value';
    final firstSave = repository.saveInspection(inspection);
    inspection.clientName = 'Final value';
    final finalSave = repository.saveInspection(inspection);

    await repository.flushPendingSaves();

    await firstSave;
    await finalSave;
    expect(
      (await repository.getInspection(inspection.id))!.clientName,
      'Final value',
    );
  });

  test(
    'searches saved inspections by work order, serial, document, technician',
    () async {
      final inspection = await createCompleteInspection(repository);

      expect(await repository.searchInspections('CYL-QA-001'), hasLength(1));
      expect(await repository.searchInspections('CYL-SN-QA-001'), hasLength(1));
      expect(
        await repository.searchInspections(inspection.documentNumber),
        hasLength(1),
      );
      expect(
        await repository.searchInspections('CTS QA Technician'),
        hasLength(1),
      );
    },
  );

  test(
    'duplicates header only with a new document number and draft status',
    () async {
      final original = await createCompleteInspection(repository);
      final completed = await repository.markComplete(original.id);
      await repository.recordGeneratedPdfPath(completed.id, '/tmp/report.pdf');
      await repository.markEmailed(completed.id);

      final duplicate = await repository.duplicateInspection(original.id);

      expect(duplicate.id, isNot(original.id));
      expect(duplicate.documentNumber, isNot(original.documentNumber));
      expect(duplicate.status, InspectionStatus.draft);
      expect(duplicate.clientName, original.clientName);
      expect(duplicate.workOrderNumber, original.workOrderNumber);
      expect(duplicate.cylinderSerialNumber, original.cylinderSerialNumber);
      expect(duplicate.photos, isEmpty);
      expect(duplicate.signatures, isEmpty);
      expect(duplicate.generatedPdfPath, isNull);
      expect(duplicate.emailedAt, isNull);
      expect(duplicate.completedAt, isNull);
    },
  );

  test('rejects report and emailed state transitions from a draft', () async {
    final draft = await repository.createInspection();

    await expectLater(
      repository.recordGeneratedPdfPath(draft.id, '/tmp/draft.pdf'),
      throwsStateError,
    );
    await expectLater(repository.markEmailed(draft.id), throwsStateError);
  });

  test(
    'requires a generated report before marking complete work emailed',
    () async {
      final inspection = await createCompleteInspection(repository);
      await repository.markComplete(inspection.id);

      await expectLater(
        repository.markEmailed(inspection.id),
        throwsStateError,
      );
    },
  );
}
