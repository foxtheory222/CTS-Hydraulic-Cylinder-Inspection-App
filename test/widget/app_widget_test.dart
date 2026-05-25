import 'dart:io';

import 'package:cts_hydraulic_cylinder_inspection_app/app.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/services/app_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/inspection_test_utils.dart';

void main() {
  testWidgets('dashboard empty state and new inspection form render', (
    tester,
  ) async {
    final services = await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp('widget_app_');
      return AppServices.createForDirectory(
        rootDirectory: root,
        clock: fixedNow,
        useGeneratedMedia: true,
      );
    });

    await tester.pumpWidget(
      CtsHydraulicCylinderInspectionApp(services: services!),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('CTS Hydraulic Cylinder Inspection App'), findsWidgets);
    expect(find.text('No inspections saved yet.'), findsOneWidget);

    final inspection = await tester.runAsync(() {
      return services.repository.createInspection();
    });
    await tester.pumpWidget(
      CtsHydraulicCylinderInspectionApp(services: services),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: InspectionFormScreen(
          services: services,
          inspectionId: inspection!.id,
          initialInspection: inspection,
        ),
      ),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Job / Client / Cylinder Header'), findsWidgets);
    expect(find.text('Client / Customer'), findsOneWidget);
    expect(find.text('Technician Signature'), findsNothing);
  });

  testWidgets(
    'client signature block appears directly below technician block',
    (tester) async {
      final services = await tester.runAsync(() async {
        final root = await Directory.systemTemp.createTemp('signature_widget_');
        return AppServices.createForDirectory(
          rootDirectory: root,
          clock: fixedNow,
          useGeneratedMedia: true,
        );
      });

      await tester.pumpWidget(
        CtsHydraulicCylinderInspectionApp(services: services!),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 200));
      final inspection = await tester.runAsync(() {
        return services.repository.createInspection();
      });
      await tester.pumpWidget(
        MaterialApp(
          home: InspectionFormScreen(
            services: services,
            inspectionId: inspection!.id,
            initialInspection: inspection,
          ),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 200));
      await tester.drag(
        find.byKey(const ValueKey('section-nav-list')),
        const Offset(0, -700),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('nav-signatures')));
      await tester.pump(const Duration(milliseconds: 200));

      final technicianTop = tester.getTopLeft(
        find.text('Technician Signature'),
      );
      final clientTop = tester.getTopLeft(find.text('Client Signature'));
      expect(clientTop.dy, greaterThan(technicianTop.dy));
      expect(find.text('Client unavailable/refused'), findsOneWidget);
    },
  );
}
