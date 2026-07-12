import 'package:cts_hydraulic_cylinder_inspection_app/app.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/services/app_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('full hydraulic cylinder inspection flow', (tester) async {
    final services = await AppServices.createDefault(useGeneratedMedia: true);
    await services.repository.clearAll();

    await tester.pumpWidget(
      CtsHydraulicCylinderInspectionApp(services: services),
    );
    Future<void> pumpApp() async {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 35)),
      );
      await tester.pump();
    }

    await pumpApp();

    expect(find.text('CTS Hydraulic Cylinder Inspection App'), findsWidgets);

    Future<void> pumpUntil(
      Finder finder, {
      Duration timeout = const Duration(seconds: 10),
    }) async {
      final end = DateTime.now().add(timeout);
      while (DateTime.now().isBefore(end)) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        if (finder.evaluate().isNotEmpty) return;
      }
      expect(finder, findsWidgets);
    }

    Future<void> dismissKeyboard() async {
      if (tester.testTextInput.isRegistered) {
        await tester.testTextInput.receiveAction(TextInputAction.done);
        tester.testTextInput.hide();
      }
      FocusManager.instance.primaryFocus?.unfocus();
      await pumpApp();
      await tester.pump(const Duration(milliseconds: 120));
    }

    Future<void> reveal(Finder finder) async {
      await dismissKeyboard();
      try {
        await tester.scrollUntilVisible(
          finder,
          260,
          scrollable: find.byType(Scrollable).last,
          maxScrolls: 30,
        );
      } catch (_) {
        await tester.ensureVisible(finder);
      }
      await tester.ensureVisible(finder);
      await pumpApp();
    }

    await tester.tap(find.byKey(const ValueKey('new-inspection-button')));
    await pumpUntil(find.byKey(const ValueKey('field-clientName')));

    Future<void> enter(String key, String value) async {
      final finder = find.byKey(ValueKey(key));
      await reveal(finder);
      await tester.enterText(finder, value);
      await dismissKeyboard();
    }

    Future<void> tapVisible(Finder finder) async {
      await reveal(finder);
      await tester.tap(finder);
      await pumpApp();
    }

    Future<void> tapNav(String sectionKey) async {
      await dismissKeyboard();
      final finder = find.byKey(ValueKey('nav-$sectionKey'));
      final navScrollable = find.descendant(
        of: find.byKey(const ValueKey('section-nav-list')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        finder,
        180,
        scrollable: navScrollable,
        maxScrolls: 12,
      );
      await pumpUntil(finder);
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await pumpApp();
    }

    await enter('field-clientName', 'Combined Technical Services QA');
    await enter('field-projectMachine', 'Cylinder QA Test Bench');
    await enter('field-workOrderNumber', 'CYL-QA-001');
    await enter('field-customerReference', 'QA-PO-001');
    await enter('field-assetEquipmentName', 'Hydraulic Cylinder Test Unit');
    await enter('field-locationSite', 'Live QA Test Location');
    await enter('field-technicianName', 'CTS QA Technician');
    await enter('field-servicingShop', 'CTS Test Shop');
    await enter('field-cylinderType', 'Double Acting Hydraulic Cylinder');
    await enter('field-cylinderSerialNumber', 'CYL-SN-QA-001');

    await tapNav('equipment');
    await enter('equipment-boreSize', '100');
    await enter('equipment-rodDiameter', '60');
    await enter('equipment-strokeLength', '500');
    await enter('equipment-workingPressure', '210');
    await enter('equipment-oemManufacturer', 'QA Manufacturer');
    await enter('equipment-machineApplication', 'Test bench application');
    await enter(
      'equipment-clevisAndBearings',
      'Clevis and bearing condition checked',
    );

    await tapNav('visual');
    Future<void> setFinding(
      String itemKey,
      String ratingKey,
      String comment, {
      bool photo = false,
    }) async {
      final conditionFinder = find.byKey(
        ValueKey('condition-$itemKey-$ratingKey'),
      );
      await tapVisible(conditionFinder);
      await enter('finding-comment-$itemKey', comment);
      if (photo) {
        final photoFinder = find.byKey(
          ValueKey('photo-camera-visual_inspection-$itemKey'),
        );
        await tapVisible(photoFinder);
      }
    }

    await setFinding(
      'hydraulic_oil_leakage',
      'monitor',
      'Leakage noted at rod seal area.',
      photo: true,
    );
    await setFinding(
      'cylinder_barrel',
      'satisfactory',
      'External barrel condition checked.',
    );
    await setFinding(
      'chrome_rod_surface',
      'unsatisfactory',
      'Rod surface damage observed.',
      photo: true,
    );
    await setFinding(
      'mounting_points',
      'satisfactory',
      'Mounting points checked.',
    );
    await setFinding(
      'corrosion_or_contamination',
      'monitor',
      'Contamination evidence present.',
      photo: true,
    );
    await setFinding(
      'piston_seal_condition',
      'unsatisfactory',
      'Piston seal wear observed.',
      photo: true,
    );
    await setFinding(
      'rod_seal_condition',
      'unsatisfactory',
      'Rod seal requires replacement.',
      photo: true,
    );
    await setFinding(
      'wear_ring_condition',
      'monitor',
      'Wear ring condition should be monitored.',
      photo: true,
    );
    await setFinding(
      'barrel_internal_scoring',
      'critical',
      'Internal scoring observed.',
      photo: true,
    );
    await setFinding(
      'piston_condition',
      'monitor',
      'Piston condition should be monitored.',
      photo: true,
    );
    await setFinding(
      'rod_straightness_condition',
      'monitor',
      'Rod straightness should be checked during repair.',
      photo: true,
    );
    final criticalAck = find.byKey(const ValueKey('critical-acknowledged'));
    await tapVisible(criticalAck);

    await tapNav('measurements');
    for (final item in [
      'rod_diameter',
      'barrel_id',
      'rod_straightness',
      'chrome_thickness',
      'seal_groove_wear',
    ]) {
      await enter('measurement-value-$item', '100');
      await enter('measurement-tolerance-$item', '+/- 0.10');
      await tapVisible(find.byKey(ValueKey('measurement-result-$item-pass')));
    }

    await tapNav('failure');
    await enter(
      'failure-observed',
      'Cylinder shows leakage at rod seal area with visible rod surface damage and suspected internal barrel scoring.',
    );
    for (final cause in [
      'Contaminated hydraulic oil',
      'Misalignment',
      'Seal deterioration',
      'Shock loading',
    ]) {
      await tester.tap(find.byKey(ValueKey('cause-$cause')));
      await pumpApp();
    }
    await enter('failure-customCause', 'Contamination-related wear');
    await enter(
      'failure-primary',
      'Seal deterioration with contamination-related wear',
    );
    await enter(
      'failure-summary',
      'Inspection findings indicate seal wear, rod surface damage, and internal scoring. Corrective repair is required before return to service.',
    );

    await tapNav('photos');
    for (final prompt in [
      'overall_cylinder_condition',
      'rod_surface_damage',
      'barrel_scoring',
      'seal_failure',
      'piston_wear',
    ]) {
      final promptFinder = find.byKey(
        ValueKey('photo-camera-photographic_evidence-$prompt'),
      );
      await tapVisible(promptFinder);
    }

    await tapNav('repairs');
    for (final repair in [
      'Replace seal kit',
      'Re-chrome rod',
      'Replace piston wear rings',
      'Hone cylinder barrel',
      'Flush hydraulic system',
      'Replace hydraulic filters',
    ]) {
      await tapVisible(find.byKey(ValueKey('repair-$repair')));
    }
    await enter(
      'repair-custom',
      'Inspect and replace damaged clevis bearing if excessive play is confirmed.',
    );
    await tapVisible(find.byKey(const ValueKey('add-custom-repair')));

    await tapNav('conclusion');
    await tapVisible(find.byKey(const ValueKey('conclusion-repairable')));
    await enter(
      'conclusion-explanation',
      'Cylinder is repairable subject to rod surface restoration, seal kit replacement, barrel honing, and component inspection.',
    );

    await tapNav('signatures');
    await enter('signature-name-technician', 'CTS QA Technician');
    await reveal(find.byKey(const ValueKey('signature-pad-technician')));
    await tester.drag(
      find.byKey(const ValueKey('signature-pad-technician')),
      const Offset(120, 24),
    );
    await pumpApp();
    await tapVisible(find.byKey(const ValueKey('signature-save-technician')));
    await enter('signature-name-client', 'QA Client Representative');
    await enter('signature-title-client', 'Customer Representative');
    await reveal(find.byKey(const ValueKey('signature-pad-client')));
    await tester.drag(
      find.byKey(const ValueKey('signature-pad-client')),
      const Offset(120, -24),
    );
    await pumpApp();
    await tapVisible(find.byKey(const ValueKey('signature-save-client')));

    await tapNav('review');
    await tapVisible(find.byKey(const ValueKey('complete-inspection-button')));
    await pumpUntil(
      find.text('Status: Complete'),
      timeout: const Duration(seconds: 12),
    );
    if (find.text('Status: Complete').evaluate().isEmpty) {
      final savedForDebug = await services.repository.listInspections();
      final validation = services.repository.validationService
          .validateForCompletion(savedForDebug.first);
      fail('Completion failed: ${validation.messages.join(' | ')}');
    }
    expect(find.text('Status: Complete'), findsWidgets);

    await tapVisible(find.byKey(const ValueKey('generate-pdf-button')));
    await pumpUntil(
      find.textContaining('PDF report generated'),
      timeout: const Duration(seconds: 12),
    );
    expect(find.textContaining('PDF report generated'), findsOneWidget);

    await tapVisible(find.byKey(const ValueKey('share-report-button')));
    await pumpUntil(
      find.byKey(const ValueKey('mark-emailed-button')),
      timeout: const Duration(seconds: 8),
    );
    await tapVisible(find.byKey(const ValueKey('mark-emailed-button')));
    await pumpUntil(
      find.text('Status: Emailed'),
      timeout: const Duration(seconds: 8),
    );
    expect(find.text('Status: Emailed'), findsWidgets);

    await tester.tap(find.byTooltip('Back'));
    await pumpUntil(find.byKey(const ValueKey('dashboard-search')));
    await tester.enterText(
      find.byKey(const ValueKey('dashboard-search')),
      'CYL-SN-QA-001',
    );
    final duplicateButton = find.byKey(
      const ValueKey('duplicate-first-inspection'),
    );
    final searchDeadline = DateTime.now().add(const Duration(seconds: 10));
    while (DateTime.now().isBefore(searchDeadline)) {
      await pumpApp();
      if (tester.widget<OutlinedButton>(duplicateButton).onPressed != null) {
        break;
      }
    }
    expect(
      tester.widget<OutlinedButton>(duplicateButton).onPressed,
      isNotNull,
      reason: 'The persisted cylinder must be returned by serial search.',
    );
    final persistedBeforeDuplicate = await services.repository
        .listInspections();
    expect(persistedBeforeDuplicate, hasLength(1));
    expect(
      persistedBeforeDuplicate.single.cylinderSerialNumber,
      'CYL-SN-QA-001',
    );
    await dismissKeyboard();
    final savedRecord = find.byKey(
      ValueKey('inspection-record-${persistedBeforeDuplicate.single.id}'),
    );
    final dashboardScrollable = find
        .descendant(
          of: find.byKey(const ValueKey('dashboard-list')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      savedRecord,
      260,
      scrollable: dashboardScrollable,
      maxScrolls: 20,
    );
    await pumpUntil(savedRecord);
    expect(find.textContaining('CYL-QA-001'), findsWidgets);

    await tester.scrollUntilVisible(
      duplicateButton,
      -260,
      scrollable: dashboardScrollable,
      maxScrolls: 20,
    );
    await tester.tap(duplicateButton);
    await pumpApp();
    await pumpUntil(
      find.textContaining('Duplicate created'),
      timeout: const Duration(seconds: 8),
    );
    expect(find.textContaining('Duplicate created'), findsOneWidget);

    final saved = await services.repository.listInspections();
    expect(saved, hasLength(2));
    expect(saved.first.documentNumber, isNot(saved.last.documentNumber));
    expect(saved.any((inspection) => inspection.photos.isEmpty), isTrue);
  });
}
