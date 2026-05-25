import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../data/models/cylinder_inspection.dart';

abstract class PhotoPickerGateway {
  Future<XFile?> pickFromCamera();
  Future<XFile?> pickFromGallery();
}

class ImagePickerGateway implements PhotoPickerGateway {
  ImagePickerGateway({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<XFile?> pickFromCamera() =>
      _picker.pickImage(source: ImageSource.camera, imageQuality: 88);

  @override
  Future<XFile?> pickFromGallery() =>
      _picker.pickImage(source: ImageSource.gallery, imageQuality: 88);
}

class PhotoService {
  PhotoService({
    required Directory rootDirectory,
    required DateTime Function() clock,
    PhotoPickerGateway? pickerGateway,
    this.useGeneratedMedia = false,
  }) : _rootDirectory = rootDirectory,
       _clock = clock,
       _pickerGateway = pickerGateway ?? ImagePickerGateway();

  final Directory _rootDirectory;
  final DateTime Function() _clock;
  final PhotoPickerGateway _pickerGateway;
  final bool useGeneratedMedia;

  Future<InspectionPhoto?> addFromCamera({
    required CylinderInspection inspection,
    required String sectionKey,
    required String itemKey,
    String caption = '',
  }) async {
    if (useGeneratedMedia) {
      return addBytes(
        inspection: inspection,
        sectionKey: sectionKey,
        itemKey: itemKey,
        bytes: _samplePngBytes,
        caption: caption.isEmpty ? 'Photo evidence' : caption,
      );
    }
    final picked = await _pickerGateway.pickFromCamera();
    if (picked == null) return null;
    return _copyPicked(
      inspection: inspection,
      sectionKey: sectionKey,
      itemKey: itemKey,
      picked: picked,
      caption: caption,
    );
  }

  Future<InspectionPhoto?> addFromGallery({
    required CylinderInspection inspection,
    required String sectionKey,
    required String itemKey,
    String caption = '',
  }) async {
    if (useGeneratedMedia) {
      return addBytes(
        inspection: inspection,
        sectionKey: sectionKey,
        itemKey: itemKey,
        bytes: _samplePngBytes,
        caption: caption.isEmpty ? 'Photo evidence' : caption,
      );
    }
    final picked = await _pickerGateway.pickFromGallery();
    if (picked == null) return null;
    return _copyPicked(
      inspection: inspection,
      sectionKey: sectionKey,
      itemKey: itemKey,
      picked: picked,
      caption: caption,
    );
  }

  Future<InspectionPhoto> addBytes({
    required CylinderInspection inspection,
    required String sectionKey,
    required String itemKey,
    required List<int> bytes,
    String caption = '',
  }) async {
    _ensurePhotoLimit(inspection, sectionKey, itemKey);
    final id = const Uuid().v4();
    final file = await _photoFile(inspection.id, id, 'png');
    await file.writeAsBytes(bytes, flush: true);
    return InspectionPhoto(
      id: id,
      inspectionId: inspection.id,
      sectionKey: sectionKey,
      itemKey: itemKey,
      filePath: file.path,
      caption: caption,
      capturedAt: _clock(),
      sortOrder: inspection.photosFor(sectionKey, itemKey).length,
    );
  }

  Future<InspectionPhoto> _copyPicked({
    required CylinderInspection inspection,
    required String sectionKey,
    required String itemKey,
    required XFile picked,
    required String caption,
  }) async {
    _ensurePhotoLimit(inspection, sectionKey, itemKey);
    final id = const Uuid().v4();
    final extension = picked.name.split('.').last.toLowerCase();
    final file = await _photoFile(inspection.id, id, extension);
    await File(picked.path).copy(file.path);
    return InspectionPhoto(
      id: id,
      inspectionId: inspection.id,
      sectionKey: sectionKey,
      itemKey: itemKey,
      filePath: file.path,
      caption: caption,
      capturedAt: _clock(),
      sortOrder: inspection.photosFor(sectionKey, itemKey).length,
    );
  }

  void _ensurePhotoLimit(
    CylinderInspection inspection,
    String sectionKey,
    String itemKey,
  ) {
    if (inspection.photosFor(sectionKey, itemKey).length >= 10) {
      throw StateError('Maximum 10 photos per item.');
    }
  }

  Future<File> _photoFile(
    String inspectionId,
    String id,
    String extension,
  ) async {
    final folder = Directory(
      '${_rootDirectory.path}/inspections/$inspectionId/photos',
    );
    await folder.create(recursive: true);
    return File('${folder.path}/$id.$extension');
  }
}

final Uint8List _samplePngBytes = Uint8List.fromList(const [
  137,
  80,
  78,
  71,
  13,
  10,
  26,
  10,
  0,
  0,
  0,
  13,
  73,
  72,
  68,
  82,
  0,
  0,
  0,
  1,
  0,
  0,
  0,
  1,
  8,
  6,
  0,
  0,
  0,
  31,
  21,
  196,
  137,
  0,
  0,
  0,
  13,
  73,
  68,
  65,
  84,
  120,
  156,
  99,
  248,
  207,
  192,
  240,
  31,
  0,
  5,
  0,
  1,
  255,
  137,
  153,
  61,
  29,
  0,
  0,
  0,
  0,
  73,
  69,
  78,
  68,
  174,
  66,
  96,
  130,
]);
