/// Product identity. Keep [version] aligned with `pubspec.yaml`.
abstract final class AppInfo {
  static const name = 'Flashhh';
  static const version = '0.1.0';
  static const buildNumber = '1';

  /// In-app privacy summary bundled with the binary.
  static const privacyPolicyAsset = 'docs/store/privacy-policy.md';

  /// Default hosted privacy URL (GitHub Pages from `docs/`).
  /// Override with `--dart-define=PRIVACY_POLICY_URL=...`.
  static final privacyPolicyUrl = Uri.parse(
    'https://iclectic.github.io/flashhh-cards/store/privacy-policy.html',
  );

  static const privacyContact = 'privacy@flashhh.app';
}
