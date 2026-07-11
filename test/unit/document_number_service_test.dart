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

  test('allocates unique sequential numbers to concurrent callers', () async {
    final root = await Directory.systemTemp.createTemp('concurrent_docs_');
    final service = DocumentNumberService(
      rootDirectory: root,
      clock: () => DateTime(2026, 5, 23, 8),
    );

    final numbers = await Future.wait(
      List<Future<String>>.generate(20, (_) => service.nextNumber()),
    );

    expect(numbers.toSet(), hasLength(20));
    expect(numbers.first, '20260523-0001');
    expect(numbers.last, '20260523-0020');
  });
}
