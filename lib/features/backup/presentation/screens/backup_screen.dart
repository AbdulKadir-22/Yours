import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/security/backup_crypto.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../characters/presentation/providers/characters_provider.dart';
import '../../../entries/presentation/providers/entries_provider.dart';
import '../../../home/presentation/providers/home_provider.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../../tasks/presentation/providers/task_providers.dart';
import '../../domain/backup_repository.dart';

final backupStatsProvider = FutureProvider<BackupStats>((ref) async {
  return ref.watch(backupRepositoryProvider).getStats();
});

final lastExportProvider = FutureProvider<DateTime?>((ref) async {
  return ref.watch(settingsRepositoryProvider).getLastExportDate();
});

/// Import / Export backup screen supporting `.zip` and encrypted `.jbk` archives.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _encrypt = false;
  final _passController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isExporting = false;
  bool _isImporting = false;

  @override
  void dispose() {
    _passController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String _formatBackupError(Object error, {required bool isImport}) {
    if (error is SecretBoxAuthenticationError) {
      return 'Incorrect passphrase or corrupted encrypted backup file.';
    }
    if (error is FormatException) {
      return error.message;
    }
    if (error is FileSystemException) {
      final action = isImport ? 'read the backup file' : 'save the backup file';
      return 'Could not $action: ${error.message}';
    }
    return error.toString();
  }

  Future<void> _export() async {
    if (_encrypt) {
      if (_passController.text.isEmpty ||
          _passController.text != _confirmController.text) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Passphrases must match.')),
        );
        return;
      }
    }

    setState(() => _isExporting = true);
    try {
      final bytes = await ref.read(backupRepositoryProvider).exportArchive(
            passphrase: _encrypt ? _passController.text : null,
          );
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final ext = _encrypt ? 'jbk' : 'zip';
      final fileName = 'journal_backup_$stamp.$ext';

      final tempDir = await getTemporaryDirectory();
      final outFile = File(p.join(tempDir.path, fileName));
      await outFile.writeAsBytes(bytes);

      await ref.read(settingsRepositoryProvider).setLastExportDate(DateTime.now());
      ref.invalidate(lastExportProvider);

      await Share.shareXFiles([XFile(outFile.path)], text: 'Journal Backup');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: ${_formatBackupError(e, isImport: false)}'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _import() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result == null || result.files.isEmpty) return;

    final picked = result.files.single;
    if (picked.path == null && picked.bytes == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not access the selected file.')),
        );
      }
      return;
    }

    setState(() => _isImporting = true);
    try {
      final bytes = picked.path != null
          ? await File(picked.path!).readAsBytes()
          : picked.bytes!;
      String? passphrase;

      if (BackupCrypto.isEncryptedBackup(bytes)) {
        if (!mounted) return;
        passphrase = await _askPassphrase();
        if (passphrase == null || passphrase.isEmpty) {
          setState(() => _isImporting = false);
          return;
        }
      }

      final summary = await ref.read(backupRepositoryProvider).inspectArchive(
            bytes,
            passphrase: passphrase,
          );

      if (!mounted) return;
      final mode = await _askImportMode(summary);
      if (mode == null) {
        setState(() => _isImporting = false);
        return;
      }

      await ref.read(backupRepositoryProvider).importArchive(
            bytes,
            mode: mode,
            passphrase: passphrase,
          );

      ref.invalidate(entriesProvider);
      ref.invalidate(charactersProvider);
      ref.invalidate(profileProvider);
      ref.invalidate(homeStatsProvider);
      ref.invalidate(overdueTasksProvider);
      ref.invalidate(tasksForSelectedDateProvider);
      ref.invalidate(weekSummariesProvider);
      ref.invalidate(taskStatsProvider);
      ref.invalidate(backupStatsProvider);
      ref.invalidate(lastExportProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup imported successfully.')),
        );
      }
    } catch (e) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: AppColors.surfaceRaised,
            title: const Text('Import failed'),
            content: SingleChildScrollView(
              child: SelectableText(_formatBackupError(e, isImport: true)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  Future<String?> _askPassphrase() async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceRaised,
        title: const Text('Encrypted backup'),
        content: AppTextField(
          controller: controller,
          label: 'Passphrase',
          hintText: 'Enter backup passphrase',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Unlock'),
          ),
        ],
      ),
    );
  }

  Future<BackupImportMode?> _askImportMode(BackupSummary summary) {
    return showDialog<BackupImportMode>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceRaised,
        title: const Text('Import backup'),
        content: Text(
          'Found ${summary.entryCount} entries, ${summary.characterCount} characters, and ${summary.imageCount} images.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, BackupImportMode.merge),
            child: const Text('Merge with existing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, BackupImportMode.replace),
            child: const Text(
              'Replace everything',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statsAsync = ref.watch(backupStatsProvider);
    final lastExportAsync = ref.watch(lastExportProvider);

    return AppScaffold(
      header: const AppHeader(title: 'Import / Export'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Your data lives only on this device.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Export backup', style: theme.textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.xs),
                  statsAsync.when(
                    data: (s) {
                      final mb =
                          (s.totalImageBytes / (1024 * 1024)).toStringAsFixed(1);
                      return Text(
                        '${s.entryCount} entries · ${s.characterCount} characters · ${s.imageCount} images ($mb MB)',
                        style: theme.textTheme.bodySmall,
                      );
                    },
                    loading: () => Text('Calculating...', style: theme.textTheme.bodySmall),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Protect with passphrase',
                        style: theme.textTheme.bodyLarge,
                      ),
                      Switch(
                        value: _encrypt,
                        onChanged: (v) => setState(() => _encrypt = v),
                      ),
                    ],
                  ),
                  if (_encrypt) ...[
                    const SizedBox(height: AppSpacing.sm),
                    AppTextField(
                      controller: _passController,
                      label: 'Passphrase',
                      hintText: 'Enter passphrase',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppTextField(
                      controller: _confirmController,
                      label: 'Confirm passphrase',
                      hintText: 'Re-enter passphrase',
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  PrimaryButton(
                    label: 'Export backup',
                    isLoading: _isExporting,
                    onPressed: _export,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  lastExportAsync.when(
                    data: (d) => Text(
                      d == null
                          ? 'Last export: Never'
                          : 'Last export: ${DateFormatter.shortDate(d)}',
                      style: theme.textTheme.bodySmall,
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Import backup', style: theme.textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Restore from a .zip or encrypted .jbk backup file.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OutlinedPillButton(
                    label: 'Choose file',
                    isLoading: _isImporting,
                    onPressed: _import,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

