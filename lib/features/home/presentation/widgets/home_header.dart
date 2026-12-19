import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/avatar_image.dart';
import 'streak_pill.dart';

/// Top header row with time-of-day greeting, user name, streak pill, and avatar.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.userName,
    required this.streak,
    required this.now,
    required this.onAvatarTap,
    this.avatarPath,
  });

  final String userName;
  final int streak;
  final DateTime now;
  final VoidCallback onAvatarTap;
  final String? avatarPath;

  IconData _greetingIcon(DateTime time) {
    final hour = time.hour;
    if (hour < 12) return LucideIcons.sun;
    if (hour < 17) return LucideIcons.sunMedium;
    return LucideIcons.moon;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      greetingFor(now),
                      style: AppTextStyles.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Icon(
                    _greetingIcon(now),
                    size: 13,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                userName,
                style: AppTextStyles.h1,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        StreakPill(streak: streak),
        const SizedBox(width: AppSpacing.xs),
        AvatarImage(
          imagePath: avatarPath,
          size: 48,
          onTap: onAvatarTap,
          semanticLabel: 'Open settings',
        ),
      ],
    );
  }
}

