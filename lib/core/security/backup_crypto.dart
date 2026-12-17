import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Encrypts and decrypts backup archives using Argon2id + AES-256-GCM.
/// File format: [magic "JBK1" (4B)] [version 1 (1B)] [salt (16B)] [nonce (12B)] [mac (16B)] [ciphertext]
class BackupCrypto {
  static const List<int> magic = [0x4A, 0x42, 0x4B, 0x31]; // "JBK1"
  static const int version = 1;

  static final Argon2id _argon2 = Argon2id(
    parallelism: 1,
    memory: 19456,
    iterations: 2,
    hashLength: 32,
  );

  static final AesGcm _aesGcm = AesGcm.with256bits();

  static bool isEncryptedBackup(Uint8List bytes) {
    if (bytes.length < 5) return false;
    for (var i = 0; i < 4; i++) {
      if (bytes[i] != magic[i]) return false;
    }
    return true;
  }

  static Future<Uint8List> encrypt(Uint8List plainBytes, String passphrase) async {
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final nonce = List<int>.generate(12, (_) => random.nextInt(256));

    final key = await _argon2.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );

    final secretBox = await _aesGcm.encrypt(
      plainBytes,
      secretKey: key,
      nonce: nonce,
    );

    final out = BytesBuilder(copy: false)
      ..add(magic)
      ..addByte(version)
      ..add(salt)
      ..add(nonce)
      ..add(secretBox.mac.bytes)
      ..add(secretBox.cipherText);

    return out.toBytes();
  }

  static Future<Uint8List> decrypt(Uint8List encryptedBytes, String passphrase) async {
    if (!isEncryptedBackup(encryptedBytes)) {
      throw const FormatException('Not a valid encrypted Journal backup.');
    }
    if (encryptedBytes.length < 49) {
      throw const FormatException('Backup file is corrupted or truncated.');
    }
    final fileVersion = encryptedBytes[4];
    if (fileVersion != version) {
      throw FormatException('Unsupported backup version: $fileVersion');
    }

    final salt = encryptedBytes.sublist(5, 21);
    final nonce = encryptedBytes.sublist(21, 33);
    final macBytes = encryptedBytes.sublist(33, 49);
    final cipherText = encryptedBytes.sublist(49);

    final key = await _argon2.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );

    final secretBox = SecretBox(
      cipherText,
      nonce: nonce,
      mac: Mac(macBytes),
    );

    final plain = await _aesGcm.decrypt(secretBox, secretKey: key);
    return Uint8List.fromList(plain);
  }

  static String sha256Hex(String input) {
    // Simple deterministic hash for duplicate entry detection.
    final bytes = utf8.encode(input);
    var hash = 0x811c9dc5;
    for (final b in bytes) {
      hash ^= b;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}

