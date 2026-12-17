import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../utils/date_formatter.dart';

/// Opens a dark-themed Material date picker.
Future<DateTime?> showJournalDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  DateTime? firstDate,
  DateTime? lastDate,
  DatePickerMode initialDatePickerMode = DatePickerMode.day,
}) {
  return showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate ?? DateTime(1900),
    lastDate: lastDate ?? DateTime.now().add(const Duration(days: 365 * 5)),
    initialDatePickerMode: initialDatePickerMode,
    builder: (context, child) {
      return Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppColors.primaryButton,
            onPrimary: AppColors.primaryButtonText,
            surface: AppColors.surfaceRaised,
            onSurface: AppColors.textPrimary,
          ),
          dialogTheme: const DialogThemeData(
            backgroundColor: AppColors.surface,
          ),
        ),
        child: child!,
      );
    },
  );
}

/// Outlined date picker field matching AppTextField styling.
class DatePickerField extends StatelessWidget {
  const DatePickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.hintText = 'Select date',
    this.initialDatePickerMode = DatePickerMode.day,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final String hintText;
  final DatePickerMode initialDatePickerMode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        InkWell(
          onTap: () async {
            final picked = await showJournalDatePicker(
              context: context,
              initialDate: value ?? DateTime.now(),
              initialDatePickerMode: initialDatePickerMode,
            );
            if (picked != null) {
              onChanged(picked);
            }
          },
          borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
              border: Border.all(color: scheme.outline, width: 1),
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.calendar,
                  size: 18,
                  color: scheme.onSurface.withValues(alpha: 0.6),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    value != null ? DateFormatter.shortDate(value!) : hintText,
                    style: value != null
                        ? theme.textTheme.bodyLarge
                        : theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurface.withValues(alpha: 0.4),
                          ),
                  ),
                ),
                if (value != null)
                  IconButton(
                    icon: const Icon(LucideIcons.x, size: 16),
                    onPressed: () => onChanged(null),
                    tooltip: 'Clear date',
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

