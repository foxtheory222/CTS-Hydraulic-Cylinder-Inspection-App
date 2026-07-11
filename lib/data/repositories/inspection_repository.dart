import 'dart:convert';
import 'dart:io';

import 'package:uuid/uuid.dart';

import '../../core/file_utils.dart';
import '../../services/document_number_service.dart';
import '../../services/inspection_defaults_service.dart';
import '../../services/inspection_validation_service.dart';
import '../../services/photo_service.dart';
import '../../services/signature_service.dart';
import '../models/cylinder_inspection.dart';

class InspectionRepository {
  InspectionRepository({
    required this.rootDirectory,
    DateTime Function()? clock,
    PhotoService? photoService,
    SignatureService? signatureService,
  }) : _clock = clock ?? DateTime.now,
       documentNumberService = DocumentNumberService(
         rootDirectory: rootDirectory,
         clock: clock,
       ),
       defaultsService = InspectionDefaultsService(clock: clock),
       validationService = InspectionValidationService(),
       photoService =
           photoService ??
           PhotoService(
             rootDirectory: rootDirectory,
             clock: clock ?? DateTime.now,
           ),
       signatureService =
           signatureService ??
           SignatureService(
             rootDirectory: rootDirectory,
             clock: clock ?? DateTime.now,
           );

  final Directory rootDirectory;
  final DateTime Function() _clock;
  final DocumentNumberService documentNumberService;
  final InspectionDefaultsService defaultsService;
  final InspectionValidationService validationService;
  final PhotoService photoService;
  final SignatureService signatureService;
  Future<void> _saveChain = Future<void>.value();

  Future<void> initialize() async {
    await Directory(
      '${rootDirectory.path}/inspections',
    ).create(recursive: true);
    await Directory('${rootDirectory.path}/indexes').create(recursive: true);
    await Directory('${rootDirectory.path}/reports').create(recursive: true);
    await Directory('${rootDirectory.path}/exports').create(recursive: true);
  }

  Future<void> clearAll() async {
    if (await rootDirectory.exists()) {
      await rootDirectory.delete(recursive: true);
    }
    await initialize();
  }

  Future<CylinderInspection> createInspection() async {
    await initialize();
    final id = const Uuid().v4();
    final documentNumber = await documentNumberService.nextNumber();
    final inspection = defaultsService.create(
      id: id,
      documentNumber: documentNumber,
    );
    await saveInspection(inspection, preserveEmailedState: true);
    return inspection;
  }

  Future<void> saveInspection(
    CylinderInspection inspection, {
    bool preserveEmailedState = false,
  }) {
    final future = _saveChain.then(
      (_) => _saveInspectionNow(
        inspection,
        preserveEmailedState: preserveEmailedState,
      ),
    );
    _saveChain = future.catchError((_) {});
    return future;
  }

  /// Waits for all queued writes to reach disk.
  ///
  /// Text fields save as the operator types, so callers that are about to
  /// reload a list should flush the queue to avoid briefly showing stale data.
  Future<void> flushPendingSaves() => _saveChain;

  Future<void> _saveInspectionNow(
    CylinderInspection inspection, {
    required bool preserveEmailedState,
  }) async {
    final existing = await getInspection(inspection.id);
    final now = _clock();
    inspection.updatedAt = now;
    inspection.equipmentDetails.cylinderType =
        inspection.equipmentDetails.cylinderType.isEmpty
        ? inspection.cylinderType
        : inspection.equipmentDetails.cylinderType;
    inspection.equipmentDetails.cylinderSerialNumber =
        inspection.equipmentDetails.cylinderSerialNumber.isEmpty
        ? inspection.cylinderSerialNumber
        : inspection.equipmentDetails.cylinderSerialNumber;
    inspection.actionItems = _buildActionItems(inspection);

    if (!preserveEmailedState &&
        existing != null &&
        existing.status != InspectionStatus.draft) {
      // Any content change invalidates the prior approval and report. Keeping
      // an edited record marked Complete/Emailed could send a stale PDF or let
      // an invalid inspection appear approved.
      inspection.status = InspectionStatus.draft;
      inspection.completedAt = null;
      inspection.emailedAt = null;
      inspection.generatedPdfPath = null;
    }
    final file = _inspectionFile(inspection.id);
    await FileUtils.writeAtomically(
      file,
      const JsonEncoder.withIndent('  ').convert(inspection.toJson()),
    );
  }

  Future<List<CylinderInspection>> listInspections() async {
    await initialize();
    final folder = Directory('${rootDirectory.path}/inspections');
    if (!await folder.exists()) return <CylinderInspection>[];
    final result = <CylinderInspection>[];
    await for (final entity in folder.list()) {
      if (entity is Directory) {
        final file = File('${entity.path}/inspection.json');
        if (await file.exists()) {
          final inspection = CylinderInspection.fromJson(
            Map<String, dynamic>.from(jsonDecode(await file.readAsString())),
          );
          defaultsService.applyDefaults(inspection);
          result.add(inspection);
        }
      }
    }
    result.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return result;
  }

  Future<CylinderInspection?> getInspection(String id) async {
    final file = _inspectionFile(id);
    if (!await file.exists()) return null;
    final inspection = CylinderInspection.fromJson(
      Map<String, dynamic>.from(jsonDecode(await file.readAsString())),
    );
    defaultsService.applyDefaults(inspection);
    return inspection;
  }

  Future<List<CylinderInspection>> searchInspections(String query) async {
    final normalized = query.trim().toLowerCase();
    final all = await listInspections();
    if (normalized.isEmpty) return all;
    return all.where((inspection) {
      final haystack = [
        inspection.clientName,
        inspection.projectMachine,
        inspection.workOrderNumber,
        inspection.customerReference,
        inspection.assetEquipmentName,
        inspection.locationSite,
        inspection.technicianName,
        inspection.servicingShop,
        inspection.documentNumber,
        inspection.cylinderType,
        inspection.cylinderSerialNumber,
        inspection.status.label,
      ].join(' ').toLowerCase();
      return haystack.contains(normalized);
    }).toList();
  }

  Future<CylinderInspection> markComplete(String id) async {
    final inspection = await getInspection(id);
    if (inspection == null) throw StateError('Inspection not found.');
    final result = validationService.validateForCompletion(inspection);
    if (!result.canComplete) {
      throw StateError(result.messages.join('\n'));
    }
    inspection.status = InspectionStatus.complete;
    inspection.completedAt = _clock();
    await saveInspection(inspection, preserveEmailedState: true);
    return inspection;
  }

  Future<void> recordGeneratedPdfPath(String id, String pdfPath) async {
    final inspection = await getInspection(id);
    if (inspection == null) throw StateError('Inspection not found.');
    if (inspection.status == InspectionStatus.draft) {
      throw StateError('Complete the inspection before recording a report.');
    }
    if (pdfPath.trim().isEmpty) {
      throw ArgumentError.value(pdfPath, 'pdfPath', 'A PDF path is required.');
    }
    inspection.generatedPdfPath = pdfPath;
    await saveInspection(inspection, preserveEmailedState: true);
  }

  Future<CylinderInspection> markEmailed(String id) async {
    final inspection = await getInspection(id);
    if (inspection == null) throw StateError('Inspection not found.');
    if (inspection.status == InspectionStatus.draft) {
      throw StateError('Complete the inspection before marking it emailed.');
    }
    if (inspection.generatedPdfPath?.trim().isEmpty ?? true) {
      throw StateError('Generate the PDF before marking it emailed.');
    }
    inspection.status = InspectionStatus.emailed;
    inspection.emailedAt = _clock();
    await saveInspection(inspection, preserveEmailedState: true);
    return inspection;
  }

  Future<CylinderInspection> duplicateInspection(String id) async {
    final original = await getInspection(id);
    if (original == null) throw StateError('Inspection not found.');
    final duplicate = await createInspection();
    duplicate.clientName = original.clientName;
    duplicate.projectMachine = original.projectMachine;
    duplicate.workOrderNumber = original.workOrderNumber;
    duplicate.customerReference = original.customerReference;
    duplicate.assetEquipmentName = original.assetEquipmentName;
    duplicate.locationSite = original.locationSite;
    duplicate.technicianName = original.technicianName;
    duplicate.servicingShop = original.servicingShop;
    duplicate.cylinderType = original.cylinderType;
    duplicate.cylinderSerialNumber = original.cylinderSerialNumber;
    duplicate.equipmentDetails.cylinderType =
        original.equipmentDetails.cylinderType;
    duplicate.equipmentDetails.cylinderSerialNumber =
        original.equipmentDetails.cylinderSerialNumber;
    await saveInspection(duplicate, preserveEmailedState: true);
    return duplicate;
  }

  Future<void> recordEmailRecipients(
    List<String> recipients,
    String clientName,
  ) async {
    final file = File('${rootDirectory.path}/indexes/email_recipients.json');
    final existing = <EmailRecipient>[];
    if (await file.exists()) {
      final decoded = jsonDecode(await file.readAsString()) as List;
      existing.addAll(
        decoded.map(
          (item) => EmailRecipient.fromJson(Map<String, dynamic>.from(item)),
        ),
      );
    }
    for (final recipient in recipients.where(
      (email) => email.trim().isNotEmpty,
    )) {
      final normalized = recipient.trim().toLowerCase();
      final index = existing.indexWhere(
        (record) => record.email.toLowerCase() == normalized,
      );
      if (index >= 0) {
        existing[index].usageCount += 1;
        existing[index].lastUsedAt = _clock();
        existing[index].clientName = clientName;
      } else {
        existing.add(
          EmailRecipient(
            email: normalized,
            clientName: clientName,
            lastUsedAt: _clock(),
            usageCount: 1,
          ),
        );
      }
    }
    await FileUtils.writeAtomically(
      file,
      const JsonEncoder.withIndent(
        '  ',
      ).convert(existing.map((item) => item.toJson()).toList()),
    );
  }

  File _inspectionFile(String id) =>
      File('${rootDirectory.path}/inspections/$id/inspection.json');

  List<ActionItem> _buildActionItems(CylinderInspection inspection) {
    final items = <ActionItem>[];
    for (final finding in inspection.visualFindings.where(
      (item) => item.isFlagged,
    )) {
      items.add(
        ActionItem(
          inspectionId: inspection.id,
          sourceSectionKey: 'visual_inspection',
          sourceItemKey: finding.itemKey,
          title: '${finding.itemLabel} follow-up',
          description: finding.conditionRating == ConditionRating.critical
              ? criticalWarningText
              : 'Review ${finding.itemLabel.toLowerCase()} and include corrective action as required.',
          sourceCondition: finding.conditionRating!.label,
          createdAt: _clock(),
          updatedAt: _clock(),
        ),
      );
    }
    for (final measurement in inspection.measurements.where(
      (item) => item.result.createsAction,
    )) {
      items.add(
        ActionItem(
          inspectionId: inspection.id,
          sourceSectionKey: 'measured_observations',
          sourceItemKey: measurement.itemKey,
          title: '${measurement.itemLabel} measurement follow-up',
          description:
              '${measurement.itemLabel} is marked ${measurement.result.label}. Review tolerance and repair requirements.',
          sourceCondition: measurement.result.label,
          createdAt: _clock(),
          updatedAt: _clock(),
        ),
      );
    }
    return items;
  }
}
