import 'dart:async';
import 'dart:io';

import 'package:cts_hydraulic_cylinder_inspection_app/app.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/data/models/cylinder_inspection.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/services/app_services.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/services/email_share_service.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/services/pdf_service.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/widgets/signature_block.dart';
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
    for (var attempt = 0; attempt < 20; attempt++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('No inspections saved yet.').evaluate().isNotEmpty) break;
    }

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

  testWidgets('review exposes share email controls before pdf exists', (
    tester,
  ) async {
    final services = await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp('share_widget_');
      return AppServices.createForDirectory(
        rootDirectory: root,
        clock: fixedNow,
        useGeneratedMedia: true,
      );
    });
    final inspection = await tester.runAsync(() async {
      final draft = await createCompleteInspection(services!.repository);
      return services.repository.markComplete(draft.id);
    });

    await tester.binding.setSurfaceSize(const Size(1600, 1000));
    addTearDown(() async => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: InspectionFormScreen(
          services: services!,
          inspectionId: inspection!.id,
          initialInspection: inspection,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    final reviewNav = find.byKey(const ValueKey('nav-review'));
    await tester.ensureVisible(reviewNav);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(reviewNav);
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Email recipients (comma separated)'), findsOneWidget);
    expect(find.byKey(const ValueKey('share-report-button')), findsOneWidget);
    expect(find.text('Share / Email PDF'), findsOneWidget);
  });

  testWidgets(
    'share reports pdf generation failure without changing inspection state',
    (tester) async {
      late _FailingPdfService failingPdfService;
      final services = await tester.runAsync(() async {
        final root = await Directory.systemTemp.createTemp(
          'share_pdf_failure_widget_',
        );
        final base = await AppServices.createForDirectory(
          rootDirectory: root,
          clock: fixedNow,
          useGeneratedMedia: true,
        );
        failingPdfService = _FailingPdfService(root);
        return AppServices(
          rootDirectory: base.rootDirectory,
          repository: base.repository,
          pdfService: failingPdfService,
          emailShareService: base.emailShareService,
          exportService: base.exportService,
        );
      });
      final inspection = await tester.runAsync(() async {
        final draft = await createCompleteInspection(services!.repository);
        return services.repository.markComplete(draft.id);
      });

      await _pumpReviewSection(tester, services!, inspection!);
      await _pressShareReportAndWait(tester, failingPdfService.called.future);

      expect(tester.takeException(), isNull);
      expect(find.text(_shareFailureMessage), findsOneWidget);
      final reloaded = await tester.runAsync(
        () => services.repository.getInspection(inspection.id),
      );
      expect(reloaded!.status, InspectionStatus.complete);
      expect(reloaded.generatedPdfPath, isNull);
    },
  );

  testWidgets(
    'share reports handoff failure without marking inspection emailed',
    (tester) async {
      late _ThrowingEmailShareService throwingShareService;
      final services = await tester.runAsync(() async {
        final root = await Directory.systemTemp.createTemp(
          'share_handoff_failure_widget_',
        );
        final base = await AppServices.createForDirectory(
          rootDirectory: root,
          clock: fixedNow,
          useGeneratedMedia: true,
        );
        throwingShareService = _ThrowingEmailShareService(
          repository: base.repository,
        );
        return AppServices(
          rootDirectory: base.rootDirectory,
          repository: base.repository,
          pdfService: base.pdfService,
          emailShareService: throwingShareService,
          exportService: base.exportService,
        );
      });
      final inspection = await tester.runAsync(() async {
        final draft = await createCompleteInspection(services!.repository);
        final completed = await services.repository.markComplete(draft.id);
        final pdf = File('${services.rootDirectory.path}/reports/report.pdf');
        await pdf.parent.create(recursive: true);
        await pdf.writeAsBytes(<int>[37, 80, 68, 70], flush: true);
        await services.repository.recordGeneratedPdfPath(
          completed.id,
          pdf.path,
        );
        completed.generatedPdfPath = pdf.path;
        return completed;
      });

      await _pumpReviewSection(tester, services!, inspection!);
      await _pressShareReportAndWait(
        tester,
        throwingShareService.called.future,
      );

      expect(tester.takeException(), isNull);
      expect(find.text(_shareFailureMessage), findsOneWidget);
      expect(find.text('Mark this inspection as emailed?'), findsNothing);
      final reloaded = await tester.runAsync(
        () => services.repository.getInspection(inspection.id),
      );
      expect(reloaded!.status, InspectionStatus.complete);
      expect(reloaded.generatedPdfPath, inspection.generatedPdfPath);
    },
  );

  testWidgets('share confirmation supports both defer and mark emailed', (
    tester,
  ) async {
    final services = await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp(
        'share_confirmation_widget_',
      );
      return AppServices.createForDirectory(
        rootDirectory: root,
        clock: fixedNow,
        useGeneratedMedia: true,
      );
    });
    final inspection = await tester.runAsync(() async {
      final draft = await createCompleteInspection(services!.repository);
      final completed = await services.repository.markComplete(draft.id);
      final pdf = File('${services.rootDirectory.path}/reports/report.pdf');
      await pdf.parent.create(recursive: true);
      await pdf.writeAsBytes(<int>[37, 80, 68, 70], flush: true);
      await services.repository.recordGeneratedPdfPath(completed.id, pdf.path);
      completed.generatedPdfPath = pdf.path;
      return completed;
    });

    await _pumpReviewSection(tester, services!, inspection!);
    await _tapShareAndWaitForConfirmation(tester);
    await tester.tap(find.text('Not Yet'));
    await tester.pump();
    expect(
      (await tester.runAsync(
        () => services.repository.getInspection(inspection.id),
      ))!.status,
      InspectionStatus.complete,
    );

    await _tapShareAndWaitForConfirmation(tester);
    await tester.tap(find.text('Mark Emailed'));
    for (var attempt = 0; attempt < 30; attempt++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
      if (find.text('Mark this inspection as emailed?').evaluate().isEmpty) {
        break;
      }
    }

    expect(find.text('Mark this inspection as emailed?'), findsNothing);
    expect(
      (await tester.runAsync(
        () => services.repository.getInspection(inspection.id),
      ))!.status,
      InspectionStatus.emailed,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('an edit blocks sharing a stale approved PDF', (tester) async {
    final services = await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp('stale_share_widget_');
      return AppServices.createForDirectory(
        rootDirectory: root,
        clock: fixedNow,
        useGeneratedMedia: true,
      );
    });
    final inspection = await tester.runAsync(() async {
      final draft = await createCompleteInspection(services!.repository);
      final completed = await services.repository.markComplete(draft.id);
      final pdf = File('${services.rootDirectory.path}/reports/stale.pdf');
      await pdf.parent.create(recursive: true);
      await pdf.writeAsBytes(<int>[37, 80, 68, 70], flush: true);
      await services.repository.recordGeneratedPdfPath(completed.id, pdf.path);
      completed.generatedPdfPath = pdf.path;
      return completed;
    });

    await _pumpReviewSection(tester, services!, inspection!);
    await tester.tap(find.byKey(const ValueKey('nav-conclusion')));
    await tester.pump(const Duration(milliseconds: 25));
    await tester.enterText(
      find.byKey(const ValueKey('conclusion-explanation')),
      'Changed after approval.',
    );
    await tester.tap(find.byKey(const ValueKey('nav-review')));
    await tester.pump(const Duration(milliseconds: 25));
    final shareButton = find.byKey(const ValueKey('share-report-button'));
    expect(shareButton, findsOneWidget);
    tester.widget<FilledButton>(shareButton).onPressed!();
    for (var attempt = 0; attempt < 20; attempt++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
      if (find.text(_staleApprovalMessage).evaluate().isNotEmpty) break;
    }

    expect(find.text(_staleApprovalMessage), findsOneWidget);
    expect(find.text('Mark this inspection as emailed?'), findsNothing);
    expect(
      (await tester.runAsync(
        () => services.repository.getInspection(inspection.id),
      ))!.status,
      InspectionStatus.draft,
    );
  });

  testWidgets('section navigation does not change an emailed status', (
    tester,
  ) async {
    final services = await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp('emailed_nav_widget_');
      return AppServices.createForDirectory(
        rootDirectory: root,
        clock: fixedNow,
        useGeneratedMedia: true,
      );
    });
    final emailed = await tester.runAsync(() async {
      final draft = await createCompleteInspection(services!.repository);
      final completed = await services.repository.markComplete(draft.id);
      completed.status = InspectionStatus.emailed;
      completed.emailedAt = fixedNow();
      await services.repository.saveInspection(
        completed,
        preserveEmailedState: true,
      );
      return completed;
    });

    await tester.pumpWidget(
      MaterialApp(
        home: InspectionFormScreen(
          services: services!,
          inspectionId: emailed!.id,
          initialInspection: emailed,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('nav-purpose')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(services.repository.flushPendingSaves);

    expect(
      (await tester.runAsync(
        () => services.repository.getInspection(emailed.id),
      ))!.status,
      InspectionStatus.emailed,
    );
  });

  testWidgets('reopened failure analysis shows saved custom causes', (
    tester,
  ) async {
    final services = await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp(
        'custom_cause_widget_',
      );
      return AppServices.createForDirectory(
        rootDirectory: root,
        clock: fixedNow,
        useGeneratedMedia: true,
      );
    });
    final inspection = await tester.runAsync(() async {
      final saved = await createCompleteInspection(services!.repository);
      return services.repository.getInspection(saved.id);
    });
    final persistedInspection = inspection!;
    await tester.binding.setSurfaceSize(const Size(1600, 1000));
    addTearDown(() async => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: InspectionFormScreen(
          services: services!,
          inspectionId: persistedInspection.id,
          initialInspection: persistedInspection,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('nav-failure')));
    await tester.pump(const Duration(milliseconds: 200));

    final customCause = tester.widget<TextFormField>(
      find.byKey(const ValueKey('failure-customCause')),
    );
    expect(customCause.initialValue, 'Contamination-related wear');
  });

  testWidgets('signature block rejects blank and undrawn signatures', (
    tester,
  ) async {
    var saveCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SignatureBlock(
            title: 'Technician Signature',
            type: SignatureType.technician,
            existing: null,
            onSave: (name, title, bytes) async => saveCalls += 1,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('signature-save-technician')));
    await tester.pump();
    expect(find.text('Enter the signer’s printed name.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('signature-name-technician')),
      'CTS Technician',
    );
    await tester.tap(find.byKey(const ValueKey('signature-save-technician')));
    await tester.pump();
    expect(
      find.text('Draw a signature in the box before saving.'),
      findsOneWidget,
    );
    expect(saveCalls, 0);
  });
}

const _shareFailureMessage =
    'Unable to generate or share the PDF. Please try again.';
const _staleApprovalMessage =
    'This inspection changed. Mark it Complete again before generating, exporting, or sharing a report.';

Future<void> _pumpReviewSection(
  WidgetTester tester,
  AppServices services,
  CylinderInspection inspection,
) async {
  await tester.binding.setSurfaceSize(const Size(1600, 1000));
  addTearDown(() async => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    MaterialApp(
      home: InspectionFormScreen(
        services: services,
        inspectionId: inspection.id,
        initialInspection: inspection,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 200));

  final reviewNav = find.byKey(const ValueKey('nav-review'));
  await tester.ensureVisible(reviewNav);
  await tester.tap(reviewNav);
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _pressShareReportAndWait(
  WidgetTester tester,
  Future<void> completion,
) async {
  final shareButton = find.byKey(const ValueKey('share-report-button'));
  await tester.ensureVisible(shareButton);
  await tester.pump(const Duration(milliseconds: 100));
  await tester.runAsync(() async {
    tester.widget<FilledButton>(shareButton).onPressed!();
    await completion.timeout(const Duration(seconds: 1));
  });
  await tester.pump();
}

Future<void> _tapShareAndWaitForConfirmation(WidgetTester tester) async {
  final shareButton = find.byKey(const ValueKey('share-report-button'));
  await tester.ensureVisible(shareButton);
  await tester.tap(shareButton);
  for (var attempt = 0; attempt < 120; attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 25));
    if (find.text('Mark this inspection as emailed?').evaluate().isNotEmpty) {
      return;
    }
  }
  expect(find.text('Mark this inspection as emailed?'), findsOneWidget);
}

class _FailingPdfService extends PdfService {
  _FailingPdfService(Directory root) : super(rootDirectory: root);

  final called = Completer<void>();

  @override
  Future<GeneratedPdf> generate(CylinderInspection inspection) async {
    if (!called.isCompleted) called.complete();
    throw StateError('PDF generation failed');
  }
}

class _ThrowingEmailShareService extends EmailShareService {
  _ThrowingEmailShareService({required super.repository});

  final called = Completer<void>();

  @override
  Future<bool> shareReport({
    required String inspectionId,
    required String pdfPath,
    required List<String> recipients,
    required String subject,
    required String body,
    required bool markEmailedAfterShare,
  }) async {
    if (!called.isCompleted) called.complete();
    throw StateError('Share handoff failed');
  }
}
