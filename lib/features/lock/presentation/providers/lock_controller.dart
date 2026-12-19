import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';

/// Manages app-wide lock state, background timeout (>30s), and privacy overlay.
class LockState {
  const LockState({
    required this.isLocked,
    required this.isPrivacyOverlayVisible,
    this.redirectLocation,
  });

  final bool isLocked;
  final bool isPrivacyOverlayVisible;
  final String? redirectLocation;

  LockState copyWith({
    bool? isLocked,
    bool? isPrivacyOverlayVisible,
    String? redirectLocation,
    bool clearRedirect = false,
  }) {
    return LockState(
      isLocked: isLocked ?? this.isLocked,
      isPrivacyOverlayVisible:
          isPrivacyOverlayVisible ?? this.isPrivacyOverlayVisible,
      redirectLocation:
          clearRedirect ? null : (redirectLocation ?? this.redirectLocation),
    );
  }
}

class LockController extends Notifier<LockState> with WidgetsBindingObserver {
  DateTime? _backgroundedAt;
  static const _channel = MethodChannel('com.journal.app/security');

  @override
  LockState build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() => WidgetsBinding.instance.removeObserver(this));

    final initialLocked = ref.read(initialLockEnabledProvider);
    if (initialLocked) {
      Future.microtask(() => _setSecureFlag(true));
    }
    return LockState(
      isLocked: initialLocked,
      isPrivacyOverlayVisible: false,
    );
  }

  Future<void> _setSecureFlag(bool secure) async {
    try {
      await _channel.invokeMethod('setSecure', {'secure': secure});
    } catch (_) {
      // Platform channel optional on desktop/unsupported platforms.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      this.state = this.state.copyWith(isPrivacyOverlayVisible: true);
      if (state == AppLifecycleState.paused) {
        _backgroundedAt = DateTime.now();
      }
    } else if (state == AppLifecycleState.resumed) {
      this.state = this.state.copyWith(isPrivacyOverlayVisible: false);
      final bg = _backgroundedAt;
      _backgroundedAt = null;
      if (bg != null && DateTime.now().difference(bg).inSeconds > 30) {
        lockIfEnabled();
      }
    }
  }

  Future<void> lockIfEnabled() async {
    final enabled =
        await ref.read(settingsRepositoryProvider).isAppLockEnabled();
    if (enabled) {
      state = state.copyWith(isLocked: true);
    }
  }

  void setRedirectLocation(String? location) {
    if (location != null && location != '/lock' && location != '/onboarding') {
      state = state.copyWith(redirectLocation: location);
    }
  }

  void unlock() {
    state = state.copyWith(isLocked: false, clearRedirect: true);
  }
}

final lockControllerProvider =
    NotifierProvider<LockController, LockState>(LockController.new);

class BiometricsEnabledNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    return ref.watch(settingsRepositoryProvider).isBiometricsEnabled();
  }

  Future<void> toggle(bool enabled) async {
    state = AsyncData(enabled);
    await ref.read(settingsRepositoryProvider).setBiometricsEnabled(enabled);
  }
}

final biometricsEnabledProvider =
    AsyncNotifierProvider<BiometricsEnabledNotifier, bool>(
  BiometricsEnabledNotifier.new,
);

