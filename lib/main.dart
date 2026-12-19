import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'core/database/app_database.dart';
import 'core/database/database_key_provider.dart';
import 'core/logging/local_logger.dart';
import 'core/widgets/db_recovery_screen.dart';
import 'core/widgets/error_fallback_screen.dart';

Future<void> main() async {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      GoogleFonts.config.allowRuntimeFetching = false;

      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        LocalLogger.instance.log('ERROR', 'FlutterError: ${details.exceptionAsString()}');
      };

      PlatformDispatcher.instance.onError = (error, stack) {
        LocalLogger.instance.log('ERROR', 'PlatformError: $error');
        return true;
      };

      ErrorWidget.builder = (details) => ErrorFallbackScreen(
            errorDetails: kDebugMode
                ? details.exceptionAsString()
                : details.exceptionAsString().split('\n').first,
            onRestart: () => main(),
          );

      await _bootApp();
    },
    (error, stack) {
      LocalLogger.instance.log('FATAL', 'Uncaught zone error: $error');
      runApp(
        ErrorFallbackScreen(
          errorDetails: kDebugMode
              ? error.toString()
              : error.toString().split('\n').first,
          onRestart: () => main(),
        ),
      );
    },
  );
}

Future<void> _bootApp() async {
  final keyProvider = DatabaseKeyProvider();
  try {
    final dbKey = await keyProvider.getOrCreateKey();
    final db = await AppDatabase.openEncrypted(dbKey);

    runApp(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const JournalApp(),
      ),
    );
  } catch (e) {
    LocalLogger.instance.log('ERROR', 'Database open failed: $e');
    runApp(
      DbRecoveryScreen(
        onImportBackup: () async {
          // User can restart after restoring or use in-app import once DB is reset.
          await _bootApp();
        },
        onStartFresh: () async {
          await keyProvider.deleteKey();
          await AppDatabase.deleteDatabaseFile();
          await _bootApp();
        },
      ),
    );
  }
}
