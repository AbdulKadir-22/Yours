import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';

/// Shown when the encrypted database cannot be opened or decrypted
/// (for example, after a device restore where the Keystore key was not transferred).
class DbRecoveryScreen extends StatefulWidget {
  const DbRecoveryScreen({
    super.key,
    required this.onImportBackup,
    required this.onStartFresh,
  });

  final Future<void> Function() onImportBackup;
  final Future<void> Function() onStartFresh;

  @override
  State<DbRecoveryScreen> createState() => _DbRecoveryScreenState();
}

class _DbRecoveryScreenState extends State<DbRecoveryScreen> {
  final _confirmController = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _confirmStartFresh() async {
    _confirmController.clear();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Start fresh?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This permanently erases the unreadable local database and '
              'images on this device. Type ERASE to confirm.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirmController,
              decoration: const InputDecoration(
                hintText: 'Type ERASE',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final ok = _confirmController.text.trim() == 'ERASE';
              Navigator.of(ctx).pop(ok);
            },
            child: const Text('Erase'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _busy = true);
      await widget.onStartFresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: AppColors.background,
      ),
      home: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.lock_reset_rounded,
                  size: 48,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Unable to unlock journal',
                  style: AppTextStyles.h2,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'The encryption key for your local database is missing or '
                  'invalid. This commonly happens after restoring an app '
                  'from a cloud backup. You can import an encrypted .zip '
                  'backup or start fresh.',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          setState(() => _busy = true);
                          await widget.onImportBackup();
                          if (mounted) setState(() => _busy = false);
                        },
                  child: const Text('Import from backup'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _busy ? null : _confirmStartFresh,
                  child: const Text('Start fresh (erases local data)'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
