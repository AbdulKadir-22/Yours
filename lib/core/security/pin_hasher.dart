import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Hashes and verifies 8-digit PINs using Argon2id with a random 16-byte salt
/// and constant-time comparison.
class PinHasher {
  PinHasher({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _storageKey = 'journal_pin_hash_v1';
  final FlutterSecureStorage _storage;

  final Argon2id _argon2 = Argon2id(
    parallelism: 1,
    memory: 19456, // ~19 MiB
    iterations: 2,
    hashLength: 32,
  );

  /// Hashes [pin] with a fresh 16-byte salt and returns `saltB64:hashB64`.
  Future<String> hashPin(String pin) async {
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final secretKey = await _argon2.deriveKeyFromPassword(
      password: pin,
      nonce: salt,
    );
    final hashBytes = await secretKey.extractBytes();
    return '${base64Encode(salt)}:${base64Encode(hashBytes)}';
  }

  /// Verifies [pin] against [storedHash] using constant-time comparison.
  Future<bool> verifyPin(String pin, String storedHash) async {
    final parts = storedHash.split(':');
    if (parts.length != 2) return false;

    final salt = base64Decode(parts[0]);
    final expectedHash = base64Decode(parts[1]);

    final secretKey = await _argon2.deriveKeyFromPassword(
      password: pin,
      nonce: salt,
    );
    final actualHash = await secretKey.extractBytes();

    return _constantTimeEquals(actualHash, expectedHash);
  }

  Future<void> savePin(String pin) async {
    final hashed = await hashPin(pin);
    await _storage.write(key: _storageKey, value: hashed);
  }

  Future<bool> verifyStoredPin(String pin) async {
    final stored = await _storage.read(key: _storageKey);
    if (stored == null || stored.isEmpty) return false;
    return verifyPin(pin, stored);
  }

  Future<void> clearPin() async {
    await _storage.delete(key: _storageKey);
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  /// Validates that an 8-digit PIN is not trivially weak.
  static String? validateWeakPin(String pin) {
    if (pin.length != 8 || !RegExp(r'^\d{8}$').hasMatch(pin)) {
      return 'PIN must be 8 digits.';
    }
    if (pin.split('').toSet().length == 1) {
      return 'Avoid using the same digit repeatedly.';
    }
    const sequentialAsc = '01234567890123456789';
    const sequentialDesc = '98765432109876543210';
    if (sequentialAsc.contains(pin) || sequentialDesc.contains(pin)) {
      return 'Avoid obvious sequential PINs like 12345678.';
    }
    return null;
  }
}

