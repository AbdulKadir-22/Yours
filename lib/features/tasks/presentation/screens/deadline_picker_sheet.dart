import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/glow_container.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/task.dart';
import '../../domain/utils/task_date_utils.dart';

class DeadlinePickerResult {
  const DeadlinePickerResult({
    required this.deadline,
    required this.hasTime,
    required this.repeatRule,
    required this.reminderOffsetMinutes,
  });

  final DateTime? deadline;
  final bool hasTime;
  final RepeatRule repeatRule;
  final int? reminderOffsetMinutes;
}

class DeadlinePickerSheet extends StatefulWidget {
  const DeadlinePickerSheet({
    super.key,
    this.initialDate,
    this.initialHasTime = false,
    this.initialRepeatRule = const RepeatRule(),
    this.initialReminderMinutes,
    this.weekStartWeekday = DateTime.monday,
  });

  final DateTime? initialDate;
  final bool initialHasTime;
  final RepeatRule initialRepeatRule;
  final int? initialReminderMinutes;
  final int weekStartWeekday;

  static Future<DeadlinePickerResult?> show(
    BuildContext context, {
    DateTime? initialDate,
    bool initialHasTime = false,
    RepeatRule initialRepeatRule = const RepeatRule(),
    int? initialReminderMinutes,
    int weekStartWeekday = DateTime.monday,
  }) {
    return showModalBottomSheet<DeadlinePickerResult>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => DeadlinePickerSheet(
        initialDate: initialDate,
        initialHasTime: initialHasTime,
        initialRepeatRule: initialRepeatRule,
        initialReminderMinutes: initialReminderMinutes,
        weekStartWeekday: weekStartWeekday,
      ),
    );
  }

  @override
  State<DeadlinePickerSheet> createState() => _DeadlinePickerSheetState();
}

class _DeadlinePickerSheetState extends State<DeadlinePickerSheet> {
  late DateTime _focusedMonth;
  DateTime? _selectedDate;
  late bool _hasTime;
  late TimeOfDay _time;
  late RepeatRule _repeatRule;
  int? _reminderMinutes;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = widget.initialDate ?? TaskDateUtils.dateOnly(now);
    _focusedMonth = DateTime(_selectedDate!.year, _selectedDate!.month, 1);
    _hasTime = widget.initialHasTime;
    _time = widget.initialDate != null && widget.initialHasTime
        ? TimeOfDay.fromDateTime(widget.initialDate!)
        : const TimeOfDay(hour: 18, minute: 0);
    _repeatRule = widget.initialRepeatRule;
    _reminderMinutes = widget.initialReminderMinutes;
  }

  void _setQuickTime(int hour, int minute) {
    setState(() {
      _hasTime = true;
      _time = TimeOfDay(hour: hour, minute: minute);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPm = _time.period == DayPeriod.pm;
    final formattedTime =
        '${_time.hourOfPeriod == 0 ? 12 : _time.hourOfPeriod}:${_time.minute.toString().padLeft(2, '0')} ${isPm ? 'PM' : 'AM'}';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Deadline',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  DateFormat('MMMM yyyy').format(_focusedMonth),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _MonthGrid(
              month: _focusedMonth,
              selectedDate: _selectedDate,
              weekStartWeekday: widget.weekStartWeekday,
              onSelectDate: (d) => setState(() => _selectedDate = d),
            ),
            const Divider(color: AppColors.border, height: AppSpacing.lg),
            Text(
              'Time',
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _time,
                      );
                      if (picked != null) {
                        setState(() {
                          _hasTime = true;
                          _time = picked;
                        });
                      }
                    },
                    borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceRaised,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.inputRadius),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        _hasTime ? formattedTime : 'No time',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  height: 48,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceRaised,
                    borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      _AmPmButton(
                        label: 'AM',
                        selected: !isPm,
                        onTap: () {
                          if (isPm) {
                            setState(() {
                              _hasTime = true;
                              _time = TimeOfDay(
                                hour: _time.hour - 12,
                                minute: _time.minute,
                              );
                            });
                          }
                        },
                      ),
                      _AmPmButton(
                        label: 'PM',
                        selected: isPm,
                        onTap: () {
                          if (!isPm) {
                            setState(() {
                              _hasTime = true;
                              _time = TimeOfDay(
                                hour: _time.hour + 12,
                                minute: _time.minute,
                              );
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                _QuickChip(
                  label: 'Morning',
                  selected: _hasTime && _time.hour == 9 && _time.minute == 0,
                  onTap: () => _setQuickTime(9, 0),
                ),
                _QuickChip(
                  label: 'Noon',
                  selected: _hasTime && _time.hour == 12 && _time.minute == 0,
                  onTap: () => _setQuickTime(12, 0),
                ),
                _QuickChip(
                  label: 'Evening',
                  selected: _hasTime && _time.hour == 18 && _time.minute == 0,
                  onTap: () => _setQuickTime(18, 0),
                ),
                _QuickChip(
                  label: 'Night',
                  selected: _hasTime && _time.hour == 21 && _time.minute == 0,
                  onTap: () => _setQuickTime(21, 0),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Repeat',
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: RepeatType.values.map((type) {
                  final selected = _repeatRule.type == type;
                  final label = switch (type) {
                    RepeatType.none => 'None',
                    RepeatType.daily => 'Daily',
                    RepeatType.weekly => 'Weekly',
                    RepeatType.custom => 'Custom',
                  };
                  return Expanded(
                    child: InkWell(
                      onTap: () => setState(() {
                        _repeatRule = _repeatRule.copyWith(type: type);
                      }),
                      borderRadius:
                          BorderRadius.circular(AppSpacing.pillRadius),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primaryButton
                              : Colors.transparent,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.pillRadius),
                        ),
                        child: Text(
                          label,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: selected
                                ? AppColors.primaryButtonText
                                : AppColors.textSecondary,
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            if (_repeatRule.type == RepeatType.weekly) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (i) {
                  final weekday = i + 1;
                  const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                  final selected = _repeatRule.weekdays.contains(weekday);
                  return InkWell(
                    onTap: () {
                      final next = Set<int>.from(_repeatRule.weekdays);
                      if (selected) {
                        next.remove(weekday);
                      } else {
                        next.add(weekday);
                      }
                      setState(() {
                        _repeatRule = _repeatRule.copyWith(weekdays: next);
                      });
                    },
                    borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                    child: Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? AppColors.primaryButton
                            : AppColors.surfaceRaised,
                        border: Border.all(
                          color: selected
                              ? AppColors.primaryButton
                              : AppColors.border,
                        ),
                      ),
                      child: Text(
                        letters[i],
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: selected
                              ? AppColors.primaryButtonText
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Text(
              'Reminder',
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                _QuickChip(
                  label: 'At time',
                  selected: _reminderMinutes == 0,
                  onTap: () => setState(() => _reminderMinutes = 0),
                ),
                _QuickChip(
                  label: '10 min',
                  selected: _reminderMinutes == 10,
                  onTap: () => setState(() => _reminderMinutes = 10),
                ),
                _QuickChip(
                  label: '30 min',
                  selected: _reminderMinutes == 30,
                  onTap: () => setState(() => _reminderMinutes = 30),
                ),
                _QuickChip(
                  label: '1 hour',
                  selected: _reminderMinutes == 60,
                  onTap: () => setState(() => _reminderMinutes = 60),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Done',
              onPressed: () {
                DateTime? finalDeadline;
                if (_selectedDate != null) {
                  finalDeadline = _hasTime
                      ? DateTime(
                          _selectedDate!.year,
                          _selectedDate!.month,
                          _selectedDate!.day,
                          _time.hour,
                          _time.minute,
                        )
                      : TaskDateUtils.dateOnly(_selectedDate!);
                }
                Navigator.of(context).pop(
                  DeadlinePickerResult(
                    deadline: finalDeadline,
                    hasTime: _hasTime,
                    repeatRule: _repeatRule,
                    reminderOffsetMinutes: _reminderMinutes,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.selectedDate,
    required this.weekStartWeekday,
    required this.onSelectDate,
  });

  final DateTime month;
  final DateTime? selectedDate;
  final int weekStartWeekday;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final firstWeekday = DateTime(month.year, month.month, 1).weekday;
    final leadingEmpty = (firstWeekday - weekStartWeekday + 7) % 7;

    const weekdayHeaders = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final orderedHeaders = List.generate(
      7,
      (i) => weekdayHeaders[(weekStartWeekday - 1 + i) % 7],
    );

    return Column(
      children: [
        Row(
          children: orderedHeaders
              .map(
                (h) => Expanded(
                  child: Center(
                    child: Text(
                      h,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: AppSpacing.xs),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
          ),
          itemCount: leadingEmpty + daysInMonth,
          itemBuilder: (context, index) {
            if (index < leadingEmpty) return const SizedBox.shrink();
            final dayNum = index - leadingEmpty + 1;
            final date = DateTime(month.year, month.month, dayNum);
            final isSelected = selectedDate != null &&
                TaskDateUtils.isSameDay(date, selectedDate!);

            return GestureDetector(
              onTap: () => onSelectDate(date),
              child: Center(
                child: GlowContainer(
                  enabled: isSelected,
                  blurRadius: 16,
                  opacity: 0.35,
                  borderRadius: AppSpacing.pillRadius,
                  child: Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected
                          ? AppColors.primaryButton
                          : Colors.transparent,
                    ),
                    child: Text(
                      '$dayNum',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isSelected
                            ? AppColors.primaryButtonText
                            : AppColors.textPrimary,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _AmPmButton extends StatelessWidget {
  const _AmPmButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryButton : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: selected
                ? AppColors.primaryButtonText
                : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryButton : AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
          border: Border.all(
            color: selected ? AppColors.primaryButton : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: selected
                ? AppColors.primaryButtonText
                : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

