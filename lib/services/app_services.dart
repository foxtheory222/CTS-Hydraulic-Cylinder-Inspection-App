import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../core/constants.dart';
import '../data/repositories/inspection_repository.dart';
import 'email_share_service.dart';
import 'export_service.dart';
import 'pdf_service.dart';
import 'photo_service.dart';
import 'signature_service.dart';

class AppServices {
  AppServices({
    required this.rootDirectory,
    required this.repository,
    required this.pdfService,
    required this.emailShareService,
    required this.exportService,
  });

  final Directory rootDirectory;
  final InspectionRepository repository;
  final PdfService pdfService;
  final EmailShareService emailShareService;
  final ExportService exportService;

  static Future<AppServices> createDefault({
    bool useGeneratedMedia = false,
    ShareGateway? shareGateway,
  }) async {
    final base = await getApplicationSupportDirectory();
    final root = Directory('${base.path}/$appStorageFolderName');
    return createForDirectory(
      rootDirectory: root,
      useGeneratedMedia: useGeneratedMedia,
      shareGateway: shareGateway,
    );
  }

  static Future<AppServices> createForDirectory({
    required Directory rootDirectory,
    DateTime Function()? clock,
    bool useGeneratedMedia = false,
    ShareGateway? shareGateway,
  }) async {
    final now = clock ?? DateTime.now;
    final photoService = PhotoService(
      rootDirectory: rootDirectory,
      clock: now,
      useGeneratedMedia: useGeneratedMedia,
    );
    final signatureService = SignatureService(
      rootDirectory: rootDirectory,
      clock: now,
    );
    final repository = InspectionRepository(
      rootDirectory: rootDirectory,
      clock: now,
      photoService: photoService,
      signatureService: signatureService,
    );
    await repository.initialize();
    final pdfService = PdfService(rootDirectory: rootDirectory);
    final emailShareService = EmailShareService(
      repository: repository,
      gateway:
          shareGateway ??
          (useGeneratedMedia ? RecordingShareGateway() : NativeShareGateway()),
    );
    final exportService = ExportService(rootDirectory: rootDirectory);
    return AppServices(
      rootDirectory: rootDirectory,
      repository: repository,
      pdfService: pdfService,
      emailShareService: emailShareService,
      exportService: exportService,
    );
  }
}
