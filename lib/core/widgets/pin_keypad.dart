import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../app/theme/app_spacing.dart';

/// 3x4 round outlined numeric keypad with backspace and optional leading action (e.g. biometrics).
class PinKeypad extends StatelessWidget {
  const PinKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.enabled = true,
    this.leadingAction,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final bool enabled;
  final Widget? leadingAction;

  @override
  Widget build(BuildContext context) {
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in rows) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: row
                .map((d) => _KeyButton(
                      label: d,
                      enabled: enabled,
                      onTap: () => onDigit(d),
                    ))
                .toList(),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            SizedBox(
              width: 72,
              height: 72,
              child: Center(child: leadingAction ?? const SizedBox.shrink()),
            ),
            _KeyButton(
              label: '0',
              enabled: enabled,
              onTap: () => onDigit('0'),
            ),
            Semantics(
              button: true,
              label: 'Backspace',
              child: InkWell(
                onTap: enabled ? onBackspace : null,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: Center(
                    child: Icon(
                      LucideIcons.delete,
                      size: 22,
                      color: enabled
                          ? Theme.of(context).colorScheme.onSurface
                          : Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.3),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      label: 'Digit $label',
      child: Material(
        color: scheme.surface,
        shape: CircleBorder(
          side: BorderSide(color: scheme.outline, width: 1),
        ),
        child: InkWell(
          onTap: enabled ? onTap : null,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 72,
            height: 72,
            child: Center(
              child: Text(
                label,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontSize: 24,
                  color: enabled
                      ? scheme.onSurface
                      : scheme.onSurface.withValues(alpha: 0.3),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

