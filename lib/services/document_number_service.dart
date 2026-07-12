import 'dart:convert';
import 'dart:io';

import '../core/date_time_utils.dart';
import '../core/file_utils.dart';

class DocumentNumberService {
  DocumentNumberService({
    required Directory rootDirectory,
    DateTime Function()? clock,
  }) : _rootDirectory = rootDirectory,
       _clock = clock ?? DateTime.now;

  final Directory _rootDirectory;
  final DateTime Function() _clock;
  Future<void> _counterChain = Future<void>.value();

  File get _counterFile => FileUtils.joinPath(
    _rootDirectory.path,
    'indexes/document_counter.json',
  ).let(File.new);

  Future<String> nextNumber() {
    // Serialize the read-modify-write cycle so rapid taps or concurrent callers
    // cannot receive the same document number.
    final result = _counterChain.then((_) => _nextNumberNow());
    _counterChain = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace stackTrace) {},
    );
    return result;
  }

  Future<String> _nextNumberNow() async {
    final dateKey = DateTimeUtils.documentDateKey(_clock());
    final counters = await _readCounters();
    final next = (counters[dateKey] ?? 0) + 1;
    counters[dateKey] = next;
    await FileUtils.writeAtomically(_counterFile, jsonEncode(counters));
    return '$dateKey-${next.toString().padLeft(4, '0')}';
  }

  Future<Map<String, int>> _readCounters() async {
    if (!await _counterFile.exists()) return <String, int>{};
    final decoded = jsonDecode(await _counterFile.readAsString());
    if (decoded is! Map) return <String, int>{};
    return decoded.map(
      (key, value) => MapEntry(key.toString(), (value as num).toInt()),
    );
  }
}

extension _LetString on String {
  T let<T>(T Function(String value) transform) => transform(this);
}
