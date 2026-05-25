import 'dart:io';

import 'package:share_plus/share_plus.dart';

import '../data/repositories/inspection_repository.dart';

abstract class ShareGateway {
  Future<bool> sharePdf({
    required String path,
    required String subject,
    required String body,
  });
}

class NativeShareGateway implements ShareGateway {
  @override
  Future<bool> sharePdf({
    required String path,
    required String subject,
    required String body,
  }) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, mimeType: 'application/pdf')],
        subject: subject,
        title: subject,
        text: body,
      ),
    );
    return result.status == ShareResultStatus.success ||
        result.status == ShareResultStatus.unavailable;
  }
}

class RecordingShareGateway implements ShareGateway {
  RecordingShareGateway({this.shouldSucceed = true});

  final bool shouldSucceed;
  String? lastPath;
  String? lastSubject;
  String? lastBody;

  @override
  Future<bool> sharePdf({
    required String path,
    required String subject,
    required String body,
  }) async {
    lastPath = path;
    lastSubject = subject;
    lastBody = body;
    return shouldSucceed && await File(path).exists();
  }
}

class EmailShareService {
  EmailShareService({
    required InspectionRepository repository,
    ShareGateway? gateway,
  }) : _repository = repository,
       _gateway = gateway ?? NativeShareGateway();

  final InspectionRepository _repository;
  final ShareGateway _gateway;

  Future<bool> shareReport({
    required String inspectionId,
    required String pdfPath,
    required List<String> recipients,
    required String subject,
    required String body,
    required bool markEmailedAfterShare,
  }) async {
    final inspection = await _repository.getInspection(inspectionId);
    final bodyWithRecipients = recipients.isEmpty
        ? body
        : '$body\n\nRecipients entered: ${recipients.join(', ')}';
    final shared = await _gateway.sharePdf(
      path: pdfPath,
      subject: subject,
      body: bodyWithRecipients,
    );
    if (!shared) return false;
    if (inspection != null) {
      await _repository.recordEmailRecipients(
        recipients,
        inspection.clientName,
      );
    }
    if (markEmailedAfterShare) {
      await _repository.markEmailed(inspectionId);
    }
    return true;
  }
}
