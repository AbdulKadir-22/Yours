/// Accurate privacy policy content reflecting Journal's local-only architecture.
abstract final class PrivacyPolicyContent {
  static const List<({String title, String body})> sections = [
    (
      title: 'Your data stays with you',
      body:
          'Journal is designed from the ground up as a private, single-user diary. Every entry, character note, and photo is stored exclusively on your device inside an encrypted SQLite database.',
    ),
    (
      title: 'No accounts or servers',
      body:
          'Journal does not require an account, does not connect to any cloud server, and collects zero analytics, telemetry, or crash reports.',
    ),
    (
      title: 'Images and permissions',
      body:
          'Photos you attach are converted to WebP and copied into the app’s private storage directory. Journal only accesses the photos you explicitly select.',
    ),
    (
      title: 'Backups',
      body:
          'When you export a backup, you choose where the file goes. If you enable passphrase protection, the archive is encrypted with Argon2id and AES-256-GCM before leaving the app.',
    ),
    (
      title: 'App lock and encryption',
      body:
          'Your 8-digit PIN is hashed with Argon2id and stored in your device’s secure enclave (Keystore / Keychain). The database key is also stored in hardware-backed secure storage.',
    ),
  ];
}

