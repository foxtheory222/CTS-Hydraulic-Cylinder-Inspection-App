import 'dart:io';

import 'package:cts_hydraulic_cylinder_inspection_app/data/repositories/inspection_repository.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/services/pdf_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/inspection_test_utils.dart';

void main() {
  test(
    'PDF customer-facing text avoids internal wording for ordinary data',
    () async {
      final root = await Directory.systemTemp.createTemp('regression_text_');
      final repository = InspectionRepository(
        rootDirectory: root,
        clock: fixedNow,
      );
      await repository.initialize();
      final inspection = await createCompleteInspection(repository);
      inspection.technicianName = 'CTS QA Technician';
      inspection.signatures.first.printedName = 'CTS QA Technician';
      await repository.saveInspection(inspection);
      final completed = await repository.markComplete(inspection.id);

      final report = await PdfService(rootDirectory: root).generate(completed);
      final text = report.textSnapshot.toLowerCase();

      for (final banned in [
        'prototype',
        'mock',
        'demo data',
        'fake',
        'placeholder',
        'claude',
        'google stitch',
        'mcp',
        'agents',
        'test harness',
        'internal implementation',
        'persistence layer',
        'ready for persistence',
        'regular fluid power inspection',
      ]) {
        expect(text, isNot(contains(banned)));
      }
    },
  );
}
