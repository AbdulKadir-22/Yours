import 'package:flutter/services.dart';

/// Controls Android FLAG_SECURE via MethodChannel.
abstract final class ScreenSecurityService {
  static const _channel = MethodChannel('in.ariont.yours/security');

  static Future<void> setFlagSecure(bool enabled) async {
    try {
      await _channel.invokeMethod<void>('setFlagSecure', {'enabled': enabled});
    } on MissingPluginException {
      // No-op on platforms without FLAG_SECURE (iOS/desktop/tests).
    }
  }
}
