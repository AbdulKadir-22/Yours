import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';

/// Standard screen scaffold with dark background, SafeArea, optional header,
/// and optional floating bottom navigation bar.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.header,
    this.bottomNav,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
    this.resizeToAvoidBottomInset = true,
  });

  final Widget body;
  final Widget? header;
  final Widget? bottomNav;
  final EdgeInsetsGeometry padding;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: SafeArea(
        bottom: bottomNav == null,
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (header != null)
                  Padding(
                    padding: padding,
                    child: header!,
                  ),
                Expanded(
                  child: Padding(
                    padding: padding,
                    child: body,
                  ),
                ),
              ],
            ),
            if (bottomNav != null)
              Positioned(
                left: AppSpacing.screenPadding,
                right: AppSpacing.screenPadding,
                bottom: AppSpacing.md,
                child: SafeArea(
                  top: false,
                  child: bottomNav!,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

