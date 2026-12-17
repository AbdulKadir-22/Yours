import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Manages the 256-bit SQLCipher encryption key in [FlutterSecureStorage].
/// Never logs or exposes the key in plain text.
class DatabaseKeyProvider {
  DatabaseKeyProvider({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _keyName = 'journal_db_key_v1';
  final FlutterSecureStorage _storage;

  /// Returns the existing 256-bit key (hex-encoded) or generates and persists a new one.
  Future<String> getOrCreateKey() async {
    final existing = await _storage.read(key: _keyName);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }

    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final encoded = base64UrlEncode(bytes);
    await _storage.write(key: _keyName, value: encoded);
    return encoded;
  }

  /// Deletes the stored database encryption key.
  Future<void> deleteKey() => _storage.delete(key: _keyName);
}

