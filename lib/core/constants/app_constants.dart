/// App-wide constants.
abstract final class AppConstants {
  static const String appName = 'Yours';
  static const double minEditorFontSize = 13;
  static const double defaultEditorFontSize = 15;
  static const double maxEditorFontSize = 22;

  /// Configured via `--dart-define-from-file=.env` (key: PRIVACY_POLICY_URL).
  static const String privacyPolicyUrl = String.fromEnvironment(
    'PRIVACY_POLICY_URL',
    defaultValue: 'https://example.com/privacy',
  );
}

