import 'dart:convert';
import 'dart:typed_data';

import 'package:diary/core/security/backup_crypto.dart';
import 'package:diary/features/search/data/search_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('sanitizeFtsQuery', () {
    test('strips special FTS5 characters and appends prefix wildcard', () {
      expect(sanitizeFtsQuery('kyoto'), 'kyoto*');
      expect(sanitizeFtsQuery('  "trip" (kyoto)* '), 'trip* kyoto*');
      expect(sanitizeFtsQuery('---***'), '');
    });
  });

  group('BackupCrypto', () {
    test('encrypts and decrypts bytes with magic header', () async {
      final plain = Uint8List.fromList(utf8.encode('{"entries":[]}'));
      final encrypted = await BackupCrypto.encrypt(plain, 'secret-passphrase');

      expect(BackupCrypto.isEncryptedBackup(encrypted), isTrue);
      final decrypted =
          await BackupCrypto.decrypt(encrypted, 'secret-passphrase');
      expect(utf8.decode(decrypted), '{"entries":[]}');
    });
  });
}

