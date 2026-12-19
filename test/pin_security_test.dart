import 'package:yours/core/security/pin_attempt_guard.dart';
import 'package:yours/core/security/pin_hasher.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemorySecureStorage extends FlutterSecureStorage {
  final Map<String, String> _data = {};

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      _data[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _data.remove(key);
    } else {
      _data[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      _data.remove(key);
}

void main() {
  group('PinHasher', () {
    test('hashes and verifies matching PIN, rejects wrong PIN', () async {
      final hasher = PinHasher(storage: _InMemorySecureStorage());
      final hash = await hasher.hashPin('48291037');

      expect(await hasher.verifyPin('48291037', hash), isTrue);
      expect(await hasher.verifyPin('00000000', hash), isFalse);
    });

    test('validateWeakPin rejects repeated and sequential PINs', () {
      expect(PinHasher.validateWeakPin('11111111'), isNotNull);
      expect(PinHasher.validateWeakPin('12345678'), isNotNull);
      expect(PinHasher.validateWeakPin('87654321'), isNotNull);
      expect(PinHasher.validateWeakPin('48291037'), isNull);
    });
  });

  group('PinAttemptGuard', () {
    test('escalates lockout after 5 failed attempts', () async {
      final storage = _InMemorySecureStorage();
      final now = DateTime(2026, 12, 16, 12, 0);
      final guard = PinAttemptGuard(storage: storage, nowProvider: () => now);

      for (var i = 0; i < 4; i++) {
        expect(await guard.recordFailure(), Duration.zero);
      }

      expect(await guard.recordFailure(), const Duration(seconds: 30));
      expect(await guard.recordFailure(), const Duration(minutes: 1));
      expect(await guard.recordFailure(), const Duration(minutes: 5));

      await guard.reset();
      expect(await guard.getFailedAttempts(), 0);
      expect(await guard.getRemainingLockout(), Duration.zero);
    });
  });
}

