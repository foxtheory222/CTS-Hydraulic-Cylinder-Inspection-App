import 'dart:io';

import 'package:uuid/uuid.dart';

import '../data/models/cylinder_inspection.dart';

class SignatureService {
  SignatureService({
    required Directory rootDirectory,
    required DateTime Function() clock,
  }) : _rootDirectory = rootDirectory,
       _clock = clock;

  final Directory _rootDirectory;
  final DateTime Function() _clock;

  Future<SignatureRecord> saveSignatureBytes({
    required CylinderInspection inspection,
    required SignatureType type,
    required String printedName,
    required String titlePosition,
    required List<int> bytes,
  }) async {
    if (printedName.trim().isEmpty) {
      throw ArgumentError.value(
        printedName,
        'printedName',
        'A printed name is required.',
      );
    }
    if (bytes.isEmpty) {
      throw ArgumentError.value(
        bytes,
        'bytes',
        'A drawn signature is required.',
      );
    }
    final id = const Uuid().v4();
    final folder = Directory(
      '${_rootDirectory.path}/inspections/${inspection.id}/signatures',
    );
    await folder.create(recursive: true);
    final file = File('${folder.path}/$id.png');
    await file.writeAsBytes(bytes, flush: true);
    return SignatureRecord(
      id: id,
      inspectionId: inspection.id,
      type: type,
      printedName: printedName.trim(),
      titlePosition: titlePosition.trim(),
      signatureFilePath: file.path,
      signedAt: _clock(),
    );
  }
}
