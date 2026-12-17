import 'dart:typed_data';

enum BackupImportMode { merge, replace }

class BackupSummary {
  const BackupSummary({
    required this.schemaVersion,
    required this.entryCount,
    required this.characterCount,
    required this.imageCount,
  });

  final int schemaVersion;
  final int entryCount;
  final int characterCount;
  final int imageCount;
}

class BackupStats {
  const BackupStats({
    required this.entryCount,
    required this.characterCount,
    required this.imageCount,
    required this.totalImageBytes,
  });

  final int entryCount;
  final int characterCount;
  final int imageCount;
  final int totalImageBytes;
}

abstract interface class BackupRepository {
  Future<BackupStats> getStats();
  Future<Uint8List> exportArchive({String? passphrase});
  Future<BackupSummary> inspectArchive(Uint8List bytes, {String? passphrase});
  Future<void> importArchive(
    Uint8List bytes, {
    required BackupImportMode mode,
    String? passphrase,
  });
}

