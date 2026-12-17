import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists failed PIN attempts and escalating lockout timestamps in secure storage.
/// Policy: after 5 wrong attempts, lock for 30s, 1m, 5m, 15m, then 1h.
class PinAttemptGuard {
  PinAttemptGuard({
    FlutterSecureStorage? storage,
    DateTime Function()? nowProvider,
  })  : _storage = storage ?? const FlutterSecureStorage(),
        _now = nowProvider ?? DateTime.now;

  static const String _attemptsKey = 'journal_pin_attempts_v1';
  static const String _lockoutUntilKey = 'journal_pin_lockout_until_v1';
  static const String _lastSeenKey = 'journal_pin_last_seen_v1';
  static const int maxFreeAttempts = 5;

  final FlutterSecureStorage _storage;
  final DateTime Function() _now;

  static const List<Duration> _lockoutDurations = [
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 15),
    Duration(hours: 1),
  ];

  Future<int> getFailedAttempts() async {
    final raw = await _storage.read(key: _attemptsKey);
    return int.tryParse(raw ?? '') ?? 0;
  }

  Future<Duration> getRemainingLockout() async {
    final rawUntil = await _storage.read(key: _lockoutUntilKey);
    if (rawUntil == null) return Duration.zero;
    final untilMs = int.tryParse(rawUntil);
    if (untilMs == null) return Duration.zero;

    final now = _now();
    // Guard against clock rollback: if current time is before lastSeen, keep lockout.
    final rawLastSeen = await _storage.read(key: _lastSeenKey);
    final lastSeenMs = int.tryParse(rawLastSeen ?? '');
    if (lastSeenMs != null && now.millisecondsSinceEpoch < lastSeenMs) {
      return Duration(milliseconds: untilMs - lastSeenMs)
          .isNegative
          ? Duration.zero
          : Duration(milliseconds: untilMs - lastSeenMs);
    }

    await _storage.write(
      key: _lastSeenKey,
      value: now.millisecondsSinceEpoch.toString(),
    );

    final diff = untilMs - now.millisecondsSinceEpoch;
    if (diff <= 0) return Duration.zero;
    return Duration(milliseconds: diff);
  }

  /// Records a failed attempt and returns the new lockout duration (or zero).
  Future<Duration> recordFailure() async {
    final attempts = await getFailedAttempts() + 1;
    await _storage.write(key: _attemptsKey, value: attempts.toString());

    if (attempts < maxFreeAttempts) {
      return Duration.zero;
    }

    final tier = (attempts - maxFreeAttempts).clamp(0, _lockoutDurations.length - 1);
    final duration = _lockoutDurations[tier];
    final now = _now();
    final until = now.add(duration);

    await _storage.write(
      key: _lockoutUntilKey,
      value: until.millisecondsSinceEpoch.toString(),
    );
    await _storage.write(
      key: _lastSeenKey,
      value: now.millisecondsSinceEpoch.toString(),
    );
    return duration;
  }

  Future<void> reset() async {
    await _storage.delete(key: _attemptsKey);
    await _storage.delete(key: _lockoutUntilKey);
    await _storage.delete(key: _lastSeenKey);
  }
}

