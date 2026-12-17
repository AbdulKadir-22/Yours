import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Local-only rotating diagnostic logger (max 200 lines).
/// Never logs PINs, keys, passphrases, or journal entry content.
class LocalLogger {
  LocalLogger._();
  static final LocalLogger instance = LocalLogger._();

  static const int _maxLines = 200;
  File? _logFile;

  Future<File> _getLogFile() async {
    if (_logFile != null) return _logFile!;
    final dir = await getApplicationSupportDirectory();
    _logFile = File(p.join(dir.path, 'yours_diagnostics.log'));
    return _logFile!;
  }

  Future<void> log(String level, String message) async {
    try {
      final file = await _getLogFile();
      final timestamp = DateTime.now().toIso8601String();
      final line = '[$timestamp] [$level] $message';
      final lines = await file.exists() ? await file.readAsLines() : <String>[];
      lines.add(line);
      if (lines.length > _maxLines) {
        lines.removeRange(0, lines.length - _maxLines);
      }
      await file.writeAsString('${lines.join('\n')}\n', flush: true);
    } catch (_) {
      // Never throw from logger.
    }
  }

  Future<String> readLogs() async {
    try {
      final file = await _getLogFile();
      if (!await file.exists()) return 'No diagnostic logs recorded.';
      return await file.readAsString();
    } catch (_) {
      return 'Unable to read diagnostic logs.';
    }
  }

  Future<void> clear() async {
    try {
      final file = await _getLogFile();
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}
