enum AppEnvironment { development, staging, production }

/// Runtime configuration. Secrets are not part of this object.
///
/// Override values at build time:
/// `--dart-define=APP_ENV=production`
/// `--dart-define=API_BASE_URL=https://api.example.com`
/// `--dart-define=MAX_UPLOAD_BYTES=20971520`
/// `--dart-define=MAX_GENERATED_CARDS=40`
/// `--dart-define=CRASH_INGEST_URL=https://api.example.com/v1/diagnostics/crash`
/// `--dart-define=PRIVACY_POLICY_URL=https://example.com/privacy`
/// `--dart-define=GOOGLE_SIGN_IN_CLIENT_ID=...`
/// `--dart-define=GOOGLE_SIGN_IN_SERVER_CLIENT_ID=...`
/// `--dart-define=APPLE_SIGN_IN_ENABLED=true`
/// `--dart-define=CLOUD_SYNC_ENABLED=true`
final class AppConfig {
  const AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.maxUploadBytes,
    required this.maxGeneratedCards,
    this.crashIngestUrl,
    this.privacyPolicyUrl,
    this.googleSignInClientId = '',
    this.googleSignInServerClientId = '',
    this.appleSignInEnabled = false,
    this.cloudSyncEnabled = true,
  });

  final AppEnvironment environment;
  final Uri apiBaseUrl;
  final int maxUploadBytes;
  final int maxGeneratedCards;

  /// Optional HTTPS (or local HTTP in development) crash ingest endpoint.
  final Uri? crashIngestUrl;

  /// Hosted privacy policy. Falls back to [AppInfo] when null.
  final Uri? privacyPolicyUrl;

  /// OAuth web/iOS client id. Empty means Google sign-in UI stays hidden.
  final String googleSignInClientId;

  /// Optional server client id for ID token audience checks later.
  final String googleSignInServerClientId;

  /// When true, Apple sign-in may be offered on platforms that support it.
  final bool appleSignInEnabled;

  /// When true, the HTTP sync transport is considered wired.
  final bool cloudSyncEnabled;

  bool get isProduction => environment == AppEnvironment.production;

  bool get googleSignInConfigured => googleSignInClientId.trim().isNotEmpty;

  factory AppConfig.fromEnvironment() {
    return AppConfig.parse(
      environmentName: const String.fromEnvironment(
        'APP_ENV',
        defaultValue: 'development',
      ),
      apiBaseUrl: const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'https://api.flashhh.app',
      ),
      maxUploadBytes: const int.fromEnvironment(
        'MAX_UPLOAD_BYTES',
        defaultValue: 20 * 1024 * 1024,
      ),
      maxGeneratedCards: const int.fromEnvironment(
        'MAX_GENERATED_CARDS',
        defaultValue: 40,
      ),
      crashIngestUrl: const String.fromEnvironment('CRASH_INGEST_URL'),
      privacyPolicyUrl: const String.fromEnvironment('PRIVACY_POLICY_URL'),
      googleSignInClientId: const String.fromEnvironment(
        'GOOGLE_SIGN_IN_CLIENT_ID',
      ),
      googleSignInServerClientId: const String.fromEnvironment(
        'GOOGLE_SIGN_IN_SERVER_CLIENT_ID',
      ),
      appleSignInEnabled: const bool.fromEnvironment(
        'APPLE_SIGN_IN_ENABLED',
        defaultValue: false,
      ),
      cloudSyncEnabled: const bool.fromEnvironment(
        'CLOUD_SYNC_ENABLED',
        defaultValue: true,
      ),
    );
  }

  factory AppConfig.parse({
    required String environmentName,
    required String apiBaseUrl,
    required int maxUploadBytes,
    required int maxGeneratedCards,
    String crashIngestUrl = '',
    String privacyPolicyUrl = '',
    String googleSignInClientId = '',
    String googleSignInServerClientId = '',
    bool appleSignInEnabled = false,
    bool cloudSyncEnabled = true,
  }) {
    final environment = _environment(environmentName);
    final uri = _apiBaseUrl(apiBaseUrl, environment);
    if (maxUploadBytes < 1) {
      throw StateError('MAX_UPLOAD_BYTES must be positive.');
    }
    if (maxGeneratedCards < 1 || maxGeneratedCards > 100) {
      throw StateError('MAX_GENERATED_CARDS must be between 1 and 100.');
    }
    return AppConfig(
      environment: environment,
      apiBaseUrl: uri,
      maxUploadBytes: maxUploadBytes,
      maxGeneratedCards: maxGeneratedCards,
      crashIngestUrl: _optionalUrl(
        crashIngestUrl,
        environment,
        'CRASH_INGEST_URL',
      ),
      privacyPolicyUrl: _optionalUrl(
        privacyPolicyUrl,
        environment,
        'PRIVACY_POLICY_URL',
      ),
      googleSignInClientId: googleSignInClientId.trim(),
      googleSignInServerClientId: googleSignInServerClientId.trim(),
      appleSignInEnabled: appleSignInEnabled,
      cloudSyncEnabled: cloudSyncEnabled,
    );
  }

  static AppEnvironment _environment(String name) {
    return switch (name) {
      'development' => AppEnvironment.development,
      'staging' => AppEnvironment.staging,
      'production' => AppEnvironment.production,
      _ => throw StateError('Unknown APP_ENV "$name".'),
    };
  }

  /// Production and staging require HTTPS.
  /// Development may use HTTP only for localhost, so a local backend can run.
  static Uri _apiBaseUrl(String raw, AppEnvironment environment) {
    return _requireAbsoluteUrl(raw, environment, 'API_BASE_URL');
  }

  static Uri? _optionalUrl(
    String raw,
    AppEnvironment environment,
    String name,
  ) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    return _requireAbsoluteUrl(trimmed, environment, name);
  }

  static Uri _requireAbsoluteUrl(
    String raw,
    AppEnvironment environment,
    String name,
  ) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.host.isEmpty || !uri.hasScheme) {
      throw StateError('$name is not a valid absolute URL.');
    }
    if (uri.userInfo.isNotEmpty) {
      throw StateError('$name must not contain credentials.');
    }
    final localHost = uri.host == 'localhost' || uri.host == '127.0.0.1';
    final https = uri.scheme == 'https';
    final localHttp =
        environment == AppEnvironment.development &&
        uri.scheme == 'http' &&
        localHost;
    if (!https && !localHttp) {
      throw StateError('$name must use HTTPS.');
    }
    return uri;
  }
}
