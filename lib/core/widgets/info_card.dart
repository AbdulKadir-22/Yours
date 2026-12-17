import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import 'app_card.dart';

/// Outlined info card with a title and key-value rows.
class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    this.title,
    required this.children,
  });

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          ...children,
        ],
      ),
    );
  }
}

