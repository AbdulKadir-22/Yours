import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/security/pin_attempt_guard.dart';
import '../../../../core/security/pin_hasher.dart';
import '../../../../core/security/screen_security_service.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/pin_dots.dart';
import '../../../../core/widgets/pin_keypad.dart';
import '../../../../core/widgets/progress_step_bar.dart';
import '../../../settings/presentation/providers/settings_provider.dart';

enum PinFlowMode { setup, change, disable }

/// Multi-step PIN setup, change, and disable screen.
class PinSetupScreen extends ConsumerStatefulWidget {
  const PinSetupScreen({
    super.key,
    this.mode = PinFlowMode.setup,
  });

  final PinFlowMode mode;

  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  final _pinHasher = PinHasher();
  final _attemptGuard = PinAttemptGuard();

  late int _step; // 0 = verify old (for change/disable), 1 = create, 2 = confirm
  String _pin = '';
  String? _firstPin;
  String? _errorText;
  int _errorTrigger = 0;

  @override
  void initState() {
    super.initState();
    ScreenSecurityService.setFlagSecure(true);
    _step = widget.mode == PinFlowMode.setup ? 1 : 0;
  }

  @override
  void dispose() {
    ScreenSecurityService.setFlagSecure(false);
    super.dispose();
  }

  String get _headerTitle {
    switch (widget.mode) {
      case PinFlowMode.setup:
        return 'Set app lock';
      case PinFlowMode.change:
        return 'Change PIN';
      case PinFlowMode.disable:
        return 'Disable app lock';
    }
  }

  String get _promptTitle {
    if (_step == 0) return 'Enter current PIN';
    if (_step == 1) return 'Create an 8-digit PIN';
    return 'Confirm your PIN';
  }

  String get _promptSubtitle {
    if (_step == 0) return 'Verify your identity to continue.';
    if (_step == 1) return "You'll need it every time you open Journal.";
    return 'Re-enter the same 8-digit PIN.';
  }

  Future<void> _onDigit(String digit) async {
    if (_pin.length >= 8) return;
    setState(() {
      _pin += digit;
      _errorText = null;
    });

    if (_pin.length == 8) {
      await _handleComplete(_pin);
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _handleComplete(String entered) async {
    if (_step == 0) {
      final valid = await _pinHasher.verifyStoredPin(entered);
      if (!mounted) return;
      if (!valid) {
        setState(() {
          _pin = '';
          _errorTrigger++;
          _errorText = 'Incorrect current PIN.';
        });
        return;
      }

      if (widget.mode == PinFlowMode.disable) {
        await _pinHasher.clearPin();
        await _attemptGuard.reset();
        await ref.read(appLockProvider.notifier).toggle(false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('App lock disabled')),
          );
          context.pop();
        }
        return;
      }

      setState(() {
        _step = 1;
        _pin = '';
      });
      return;
    }

    if (_step == 1) {
      final weakError = PinHasher.validateWeakPin(entered);
      if (weakError != null) {
        setState(() {
          _pin = '';
          _errorTrigger++;
          _errorText = weakError;
        });
        return;
      }
      setState(() {
        _firstPin = entered;
        _step = 2;
        _pin = '';
      });
      return;
    }

    // Step 2: confirm
    if (entered != _firstPin) {
      setState(() {
        _step = 1;
        _firstPin = null;
        _pin = '';
        _errorTrigger++;
        _errorText = 'PINs did not match. Try again.';
      });
      return;
    }

    await _pinHasher.savePin(entered);
    await _attemptGuard.reset();
    await ref.read(appLockProvider.notifier).toggle(true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.mode == PinFlowMode.change
                ? 'PIN updated'
                : 'App lock enabled',
          ),
        ),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showStepBar = _step >= 1;

    return AppScaffold(
      header: AppHeader(title: _headerTitle),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showStepBar) ...[
            Text('Step $_step of 2', style: theme.textTheme.bodySmall),
            const SizedBox(height: AppSpacing.xs),
            ProgressStepBar(currentStep: _step, totalSteps: 2),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text(_promptTitle, style: theme.textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _errorText ?? _promptSubtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: _errorText != null
                  ? AppColors.danger
                  : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          PinDots(length: _pin.length, errorTrigger: _errorTrigger),
          const SizedBox(height: AppSpacing.xl),
          PinKeypad(
            onDigit: _onDigit,
            onBackspace: _onBackspace,
          ),
          const Spacer(),
          Center(
            child: Text(
              'Avoid obvious PINs like 12345678.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}

