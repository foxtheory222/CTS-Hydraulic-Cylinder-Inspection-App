import 'dart:io';

class FileUtils {
  static String sanitizeFilePart(String value, {String fallback = 'report'}) {
    final cleaned = value
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return cleaned.isEmpty ? fallback : cleaned;
  }

  static Future<void> writeAtomically(File file, String contents) async {
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(contents, flush: true);
    if (await file.exists()) {
      try {
        await file.delete();
      } on FileSystemException {
        if (await file.exists()) rethrow;
      }
    }
    await temp.rename(file.path);
  }

  static String joinPath(String a, String b) {
    final left = a.endsWith(Platform.pathSeparator)
        ? a.substring(0, a.length - 1)
        : a;
    final right = b.startsWith(Platform.pathSeparator) ? b.substring(1) : b;
    return '$left${Platform.pathSeparator}$right';
  }
}
