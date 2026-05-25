import 'dart:io';

import 'package:cts_hydraulic_cylinder_inspection_app/services/document_number_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('generates YYYYMMDD-0001 and increments after restart', () async {
    final root = await Directory.systemTemp.createTemp('doc_numbers_');
    final service = DocumentNumberService(
      rootDirectory: root,
      clock: () => DateTime(2026, 5, 23, 8),
    );

    expect(await service.nextNumber(), '20260523-0001');
    expect(await service.nextNumber(), '20260523-0002');

    final restarted = DocumentNumberService(
      rootDirectory: root,
      clock: () => DateTime(2026, 5, 23, 9),
    );

    expect(await restarted.nextNumber(), '20260523-0003');
  });
}
