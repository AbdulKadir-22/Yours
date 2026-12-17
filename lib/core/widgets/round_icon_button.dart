import 'package:flutter/material.dart';

/// Outlined or filled-white circular icon button with a minimum 48x48 tap target.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    this.onPressed,
    this.size = 48,
    this.iconSize = 20,
    this.isFilled = false,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final bool isFilled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bgColor = isFilled ? scheme.primary : scheme.surface;
    final fgColor = isFilled ? scheme.onPrimary : scheme.onSurface;

    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: bgColor,
        shape: CircleBorder(
          side: isFilled
              ? BorderSide.none
              : BorderSide(color: scheme.outline, width: 1),
        ),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: size < 48 ? 48 : size,
            height: size < 48 ? 48 : size,
            child: Center(
              child: Icon(icon, size: iconSize, color: fgColor),
            ),
          ),
        ),
      ),
    );
  }
}

