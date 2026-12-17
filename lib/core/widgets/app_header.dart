import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../app/theme/app_spacing.dart';
import 'round_icon_button.dart';

/// Top navigation header with optional back button, centered title/subtitle,
/// and trailing actions.
class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    this.title,
    this.subtitle,
    this.onTitleTap,
    this.onBack,
    this.trailing,
    this.showBackButton = true,
  });

  final String? title;
  final String? subtitle;
  final VoidCallback? onTitleTap;
  final VoidCallback? onBack;
  final List<Widget>? trailing;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          if (showBackButton)
            RoundIconButton(
              icon: LucideIcons.arrowLeft,
              semanticLabel: 'Back',
              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            )
          else
            const SizedBox(width: 48),
          Expanded(
            child: GestureDetector(
              onTap: onTitleTap,
              behavior: HitTestBehavior.opaque,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (title != null)
                    Text(
                      title!,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (trailing != null && trailing!.isNotEmpty)
            Row(mainAxisSize: MainAxisSize.min, children: trailing!)
          else
            const SizedBox(width: 48),
        ],
      ),
    );
  }
}

