import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/security/pin_attempt_guard.dart';
import '../../../../core/security/pin_hasher.dart';
import '../../../../core/security/screen_security_service.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/pin_dots.dart';
import '../../../../core/widgets/pin_keypad.dart';
import '../providers/lock_controller.dart';

/// Full-screen 8-digit PIN unlock screen.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  final _pinHasher = PinHasher();
  final _attemptGuard = PinAttemptGuard();
  final _localAuth = LocalAuthentication();

  String _pin = '';
  int _errorTrigger = 0;
  String? _errorText;
  Duration _lockoutRemaining = Duration.zero;
  Timer? _countdownTimer;
  bool _biometricsAvailable = false;

  @override
  void initState() {
    super.initState();
    ScreenSecurityService.setFlagSecure(true);
    _checkInitialState();
  }

  @override
  void dispose() {
    ScreenSecurityService.setFlagSecure(false);
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkInitialState() async {
    final remaining = await _attemptGuard.getRemainingLockout();
    if (remaining > Duration.zero && mounted) {
      _startLockoutTimer(remaining);
    }
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      if (mounted) {
        setState(() => _biometricsAvailable = canCheck && isSupported);
      }
    } catch (_) {
      // Ignore on unsupported platforms.
    }
  }

  void _startLockoutTimer(Duration duration) {
    _countdownTimer?.cancel();
    setState(() => _lockoutRemaining = duration);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final next = _lockoutRemaining - const Duration(seconds: 1);
      if (next <= Duration.zero) {
        timer.cancel();
        setState(() {
          _lockoutRemaining = Duration.zero;
          _errorText = null;
        });
      } else {
        setState(() => _lockoutRemaining = next);
      }
    });
  }

  Future<void> _onDigit(String digit) async {
    if (_lockoutRemaining > Duration.zero || _pin.length >= 8) return;
    setState(() {
      _pin += digit;
      _errorText = null;
    });

    if (_pin.length == 8) {
      await _verifyPin(_pin);
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty || _lockoutRemaining > Duration.zero) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
    });
  }

  Future<void> _verifyPin(String pin) async {
    final valid = await _pinHasher.verifyStoredPin(pin);
    if (!mounted) return;

    if (valid) {
      await _attemptGuard.reset();
      final redirect = ref.read(lockControllerProvider).redirectLocation;
      ref.read(lockControllerProvider.notifier).unlock();
      if (mounted) {
        context.go(redirect ?? '/home');
      }
      return;
    }

    final lockout = await _attemptGuard.recordFailure();
    final attempts = await _attemptGuard.getFailedAttempts();
    final left = (PinAttemptGuard.maxFreeAttempts - attempts).clamp(0, 5);

    if (!mounted) return;
    setState(() {
      _pin = '';
      _errorTrigger++;
      _errorText = lockout > Duration.zero
          ? null
          : 'Incorrect PIN. $left ${left == 1 ? 'attempt' : 'attempts'} left.';
    });

    if (lockout > Duration.zero) {
      _startLockoutTimer(lockout);
    }
  }

  Future<void> _authenticateWithBiometrics() async {
    if (_lockoutRemaining > Duration.zero) return;
    try {
      final didAuth = await _localAuth.authenticate(
        localizedReason: 'Unlock your Journal',
        options: const AuthenticationOptions(biometricOnly: true),
      );
      if (didAuth && mounted) {
        await _attemptGuard.reset();
        final redirect = ref.read(lockControllerProvider).redirectLocation;
        ref.read(lockControllerProvider.notifier).unlock();
        if (mounted) {
          context.go(redirect ?? '/home');
        }
      }
    } catch (_) {
      // User cancelled or biometrics failed.
    }
  }

  String _formatDuration(Duration d) {
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bioEnabled = ref.watch(biometricsEnabledProvider).valueOrNull ?? false;
    final isLockedOut = _lockoutRemaining > Duration.zero;

    return AppScaffold(
      body: Column(
        children: [
          const Spacer(),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border, width: 1),
            ),
            child: const Icon(LucideIcons.lock, size: 24),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Welcome back', style: theme.textTheme.displayLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            isLockedOut
                ? 'Try again in ${_formatDuration(_lockoutRemaining)}'
                : (_errorText ?? 'Enter your 8-digit PIN'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: (isLockedOut || _errorText != null)
                  ? AppColors.danger
                  : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          PinDots(length: _pin.length, errorTrigger: _errorTrigger),
          const SizedBox(height: AppSpacing.xl),
          PinKeypad(
            enabled: !isLockedOut,
            onDigit: _onDigit,
            onBackspace: _onBackspace,
            leadingAction: (_biometricsAvailable && bioEnabled)
                ? IconButton(
                    icon: const Icon(LucideIcons.fingerprint, size: 26),
                    tooltip: 'Unlock with biometrics',
                    onPressed: _authenticateWithBiometrics,
                  )
                : null,
          ),
          const Spacer(),
          Text(
            'Forgot PIN? Reinstalling erases local data\nunless you have an export.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}

