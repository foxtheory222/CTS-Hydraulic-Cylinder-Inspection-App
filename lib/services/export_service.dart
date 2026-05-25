import 'dart:io';

import 'package:archive/archive_io.dart';

import '../core/file_utils.dart';
import '../data/models/cylinder_inspection.dart';

class ExportService {
  ExportService({required Directory rootDirectory})
    : _rootDirectory = rootDirectory;

  final Directory _rootDirectory;

  Future<String> exportInspection(CylinderInspection inspection) async {
    final archive = Archive();
    final inspectionFile = File(
      '${_rootDirectory.path}/inspections/${inspection.id}/inspection.json',
    );
    if (await inspectionFile.exists()) {
      archive.addFile(
        ArchiveFile(
          'inspection.json',
          await inspectionFile.length(),
          await inspectionFile.readAsBytes(),
        ),
      );
    }
    for (final photo in inspection.photos) {
      await _addFile(archive, photo.filePath, 'photos');
    }
    for (final signature in inspection.signatures) {
      await _addFile(archive, signature.signatureFilePath, 'signatures');
    }
    if (inspection.generatedPdfPath != null) {
      await _addFile(archive, inspection.generatedPdfPath!, 'generated_pdf');
    }

    final exports = Directory('${_rootDirectory.path}/exports');
    await exports.create(recursive: true);
    final filename =
        'CTS_Hydraulic_Cylinder_Inspection_${FileUtils.sanitizeFilePart(inspection.documentNumber)}.zip';
    final path = '${exports.path}/$filename';
    final bytes = ZipEncoder().encode(archive);
    await File(path).writeAsBytes(bytes, flush: true);
    return path;
  }

  Future<void> _addFile(Archive archive, String path, String folder) async {
    final file = File(path);
    if (!await file.exists()) return;
    archive.addFile(
      ArchiveFile(
        '$folder/${file.uri.pathSegments.last}',
        await file.length(),
        await file.readAsBytes(),
      ),
    );
  }
}
