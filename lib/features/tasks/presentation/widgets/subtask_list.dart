import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../domain/entities/task.dart';

class SubtaskProgressRing extends StatelessWidget {
  const SubtaskProgressRing({
    super.key,
    required this.done,
    required this.total,
    this.size = 22,
  });

  final int done;
  final int total;
  final double size;

  @override
  Widget build(BuildContext context) {
    final progress = total > 0 ? done / total : 0.0;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(progress: progress),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 3) / 2;

    final trackPaint = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    final fillPaint = Paint()
      ..color = AppColors.primaryButton
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        fillPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class SubtaskList extends StatelessWidget {
  const SubtaskList({
    super.key,
    required this.subtasks,
    required this.onToggle,
    this.onReorder,
  });

  final List<Subtask> subtasks;
  final ValueChanged<Subtask> onToggle;
  final void Function(int oldIndex, int newIndex)? onReorder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (subtasks.isEmpty) return const SizedBox.shrink();

    return Column(
      children: List.generate(subtasks.length, (index) {
        final sub = subtasks[index];
        return InkWell(
          onTap: () => onToggle(sub),
          borderRadius: BorderRadius.circular(AppSpacing.xs),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: sub.isDone
                        ? AppColors.primaryButton
                        : Colors.transparent,
                    border: Border.all(
                      color: sub.isDone
                          ? AppColors.primaryButton
                          : AppColors.border,
                      width: 1.5,
                    ),
                  ),
                  child: sub.isDone
                      ? const Icon(
                          LucideIcons.check,
                          size: 12,
                          color: AppColors.primaryButtonText,
                        )
                      : null,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    sub.title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: sub.isDone
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                      decoration: sub.isDone
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

