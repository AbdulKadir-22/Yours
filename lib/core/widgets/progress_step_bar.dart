import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';

/// 2-segment (or N-segment) progress bar for multi-step flows.
class ProgressStepBar extends StatelessWidget {
  const ProgressStepBar({
    super.key,
    required this.currentStep,
    this.totalSteps = 2,
  });

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: List.generate(totalSteps, (index) {
        final active = index < currentStep;
        return Expanded(
          child: Container(
            height: 3,
            margin: EdgeInsets.only(
              right: index < totalSteps - 1 ? AppSpacing.xs : 0,
            ),
            decoration: BoxDecoration(
              color: active ? scheme.primary : scheme.outline,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        );
      }),
    );
  }
}

