// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Yours';

  @override
  String get errorFallbackTitle => 'Something went wrong';

  @override
  String get errorFallbackBody =>
      'Your journal data is safe on this device. Tap below to restart the app.';

  @override
  String get restart => 'Restart';

  @override
  String get eraseAllData => 'Erase all data';

  @override
  String get shareDiagnostics => 'Share diagnostics';
}
