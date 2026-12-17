import 'dart:io';

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Circular avatar image from a local file path, with a dark placeholder
/// and an optional camera or plus badge.
class AvatarImage extends StatelessWidget {
  const AvatarImage({
    super.key,
    this.imagePath,
    this.size = 48,
    this.badgeIcon,
    this.onTap,
    this.semanticLabel = 'Profile avatar',
  });

  final String? imagePath;
  final double size;
  final IconData? badgeIcon;
  final VoidCallback? onTap;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasImage = imagePath != null && imagePath!.isNotEmpty;

    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: scheme.surface,
        border: Border.all(color: scheme.outline, width: 1),
        image: hasImage
            ? DecorationImage(
                image: FileImage(File(imagePath!)),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: hasImage
          ? null
          : Icon(
              LucideIcons.user,
              size: size * 0.44,
              color: scheme.onSurface.withValues(alpha: 0.45),
            ),
    );

    final content = Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        if (badgeIcon != null)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * 0.3,
              height: size * 0.3,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scheme.primary,
                border: Border.all(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  width: 2,
                ),
              ),
              child: Icon(
                badgeIcon,
                size: size * 0.16 < 14 ? 14 : size * 0.16,
                color: scheme.onPrimary,
              ),
            ),
          ),
      ],
    );

    return Semantics(
      button: onTap != null,
      image: true,
      label: semanticLabel,
      child: onTap != null
          ? GestureDetector(
              onTap: onTap,
              behavior: HitTestBehavior.opaque,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Center(child: content),
              ),
            )
          : content,
    );
  }
}

