import 'dart:io';

import 'package:cts_hydraulic_cylinder_inspection_app/app.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/core/theme.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/services/app_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/inspection_test_utils.dart';

void main() {
  const matrix = <({String name, Size size, double textScale})>[
    (name: 'field phone portrait', size: Size(412, 915), textScale: 1),
    (name: 'compact phone landscape', size: Size(640, 360), textScale: 1),
    (name: 'field phone landscape', size: Size(915, 412), textScale: 1.15),
    (name: 'small tablet', size: Size(1024, 600), textScale: 1),
    (name: 'tablet portrait', size: Size(800, 1280), textScale: 1.15),
    (
      name: 'large tablet accessibility',
      size: Size(1600, 1000),
      textScale: 1.3,
    ),
  ];

  for (final entry in matrix) {
    testWidgets('dashboard UI matrix: ${entry.name}', (tester) async {
      await tester.binding.setSurfaceSize(entry.size);
      tester.platformDispatcher.textScaleFactorTestValue = entry.textScale;
      addTearDown(() async {
        tester.platformDispatcher.clearTextScaleFactorTestValue();
        await tester.binding.setSurfaceSize(null);
      });
      final services = await tester.runAsync(() async {
        final root = await Directory.systemTemp.createTemp('dashboard_matrix_');
        return AppServices.createForDirectory(
          rootDirectory: root,
          clock: fixedNow,
          useGeneratedMedia: true,
        );
      });

      await tester.pumpWidget(
        CtsHydraulicCylinderInspectionApp(services: services!),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(
        find.byKey(const ValueKey('new-inspection-button')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('form UI matrix: ${entry.name}', (tester) async {
      await tester.binding.setSurfaceSize(entry.size);
      tester.platformDispatcher.textScaleFactorTestValue = entry.textScale;
      addTearDown(() async {
        tester.platformDispatcher.clearTextScaleFactorTestValue();
        await tester.binding.setSurfaceSize(null);
      });
      final services = await tester.runAsync(() async {
        final root = await Directory.systemTemp.createTemp('form_matrix_');
        return AppServices.createForDirectory(
          rootDirectory: root,
          clock: fixedNow,
          useGeneratedMedia: true,
        );
      });
      final inspection = await tester.runAsync(
        () => services!.repository.createInspection(),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildCtsTheme(Brightness.light),
          home: InspectionFormScreen(
            services: services!,
            inspectionId: inspection!.id,
            initialInspection: inspection,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Job / Client / Cylinder Header'), findsOneWidget);
      expect(find.byKey(const ValueKey('section-nav-list')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
