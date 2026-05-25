import 'dart:io';

import 'package:cts_hydraulic_cylinder_inspection_app/data/models/cylinder_inspection.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/data/repositories/inspection_repository.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/services/email_share_service.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/services/pdf_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/inspection_test_utils.dart';

void main() {
  late Directory root;
  late InspectionRepository repository;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('pdf_email_');
    repository = InspectionRepository(rootDirectory: root, clock: fixedNow);
    await repository.initialize();
  });

  test('generates a non-zero PDF with required report data', () async {
    final inspection = await createCompleteInspection(repository);
    final completed = await repository.markComplete(inspection.id);
    final pdf = await PdfService(rootDirectory: root).generate(completed);

    expect(await File(pdf.path).exists(), isTrue);
    expect(await File(pdf.path).length(), greaterThan(1000));
    expect(
      pdf.textSnapshot,
      contains(
        'CTS Hydraulic Cylinder Inspection Report with Failure Analysis',
      ),
    );
    expect(pdf.textSnapshot, contains(completed.documentNumber));
    expect(pdf.textSnapshot, contains('Combined Technical Services QA'));
    expect(pdf.textSnapshot, contains('CYL-QA-001'));
    expect(pdf.textSnapshot, contains('CYL-SN-QA-001'));
    expect(pdf.textSnapshot, contains('Visual Inspection Findings'));
    expect(pdf.textSnapshot, contains('Measured Observations'));
    expect(pdf.textSnapshot, contains('Failure Analysis'));
    expect(pdf.textSnapshot, contains('Recommended Repairs'));
    expect(pdf.textSnapshot, contains('Conclusion'));
    expect(pdf.textSnapshot, contains('Technician Signoff'));
    expect(
      pdf.textSnapshot,
      contains(
        'Critical / Out of Service condition identified. Lockout/Tagout required. Unit must not be operated until corrective action is complete.',
      ),
    );
  });

  test(
    'includes client skipped reason and beyond economical repair warning',
    () async {
      final inspection = await createCompleteInspection(
        repository,
        clientSigned: false,
        includeCritical: false,
      );
      inspection.finalConclusion = ConclusionDecision.beyondEconomicalRepair;
      inspection.conclusionExplanation =
          'Repair cost exceeds replacement value.';
      await repository.saveInspection(inspection);
      final completed = await repository.markComplete(inspection.id);

      final pdf = await PdfService(rootDirectory: root).generate(completed);

      expect(
        pdf.textSnapshot,
        contains('Client signature not obtained - Remote/internal inspection'),
      );
      expect(pdf.textSnapshot, contains('Beyond Economical Repair'));
    },
  );

  test(
    'share service marks emailed only after successful handoff confirmation',
    () async {
      final inspection = await createCompleteInspection(repository);
      final completed = await repository.markComplete(inspection.id);
      final pdf = await PdfService(rootDirectory: root).generate(completed);
      await repository.recordGeneratedPdfPath(completed.id, pdf.path);

      final shareService = EmailShareService(
        repository: repository,
        gateway: RecordingShareGateway(shouldSucceed: true),
      );
      final shared = await shareService.shareReport(
        inspectionId: completed.id,
        pdfPath: pdf.path,
        recipients: ['qa@example.com'],
        subject:
            'CTS Hydraulic Cylinder Inspection Report - ${completed.documentNumber}',
        body: 'Attached report.',
        markEmailedAfterShare: true,
      );

      expect(shared, isTrue);
      expect(
        (await repository.getInspection(completed.id))!.status,
        InspectionStatus.emailed,
      );

      final failedInspection = await createCompleteInspection(repository);
      final failedShare = EmailShareService(
        repository: repository,
        gateway: RecordingShareGateway(shouldSucceed: false),
      );
      final failed = await failedShare.shareReport(
        inspectionId: failedInspection.id,
        pdfPath: pdf.path,
        recipients: ['qa@example.com'],
        subject: 'Subject',
        body: 'Body',
        markEmailedAfterShare: true,
      );

      expect(failed, isFalse);
      expect(
        (await repository.getInspection(failedInspection.id))!.status,
        InspectionStatus.draft,
      );
    },
  );
}
