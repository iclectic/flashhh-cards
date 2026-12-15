import '../../../core/analytics/analytics_client.dart';
import '../../../core/analytics/analytics_event.dart';
import '../../../core/utilities/clock.dart';
import '../../../core/utilities/id_generator.dart';
import '../domain/account_repository.dart';
import '../domain/auth_service.dart';
import '../domain/auth_session.dart';
import '../domain/social_identity.dart';
import '../domain/user_account.dart';
import 'secure_auth_session_store.dart';

/// Device-local account linking. Google/Apple run only when configured.
final class LocalAuthService implements AuthService {
  LocalAuthService({
    required AccountRepository accounts,
    required SecureAuthSessionStore sessions,
    required IdGenerator ids,
    required Clock clock,
    required AnalyticsClient analytics,
    required SocialIdentityGateway social,
  }) : _accounts = accounts,
       _sessions = sessions,
       _ids = ids,
       _clock = clock,
       _analytics = analytics,
       _social = social;

  final AccountRepository _accounts;
  final SecureAuthSessionStore _sessions;
  final IdGenerator _ids;
  final Clock _clock;
  final AnalyticsClient _analytics;
  final SocialIdentityGateway _social;

  SocialIdentityGateway get social => _social;

  @override
  Future<({UserAccount account, AuthSession session})> linkEmail({
    required String email,
    required String displayName,
  }) async {
    final account = await _accounts.linkEmail(
      email: email,
      displayName: displayName,
    );
    return _persistSession(account: account, provider: AuthProvider.email);
  }

  @override
  Future<({UserAccount account, AuthSession session})>
  signInWithGoogle() async {
    final identity = await _social.signInWithGoogle();
    final account = await _accounts.linkProvider(
      provider: AuthProvider.google,
      email: identity.email,
      displayName: identity.displayName,
    );
    return _persistSession(account: account, provider: AuthProvider.google);
  }

  @override
  Future<({UserAccount account, AuthSession session})> signInWithApple() async {
    final identity = await _social.signInWithApple();
    final account = await _accounts.linkProvider(
      provider: AuthProvider.apple,
      email: identity.email,
      displayName: identity.displayName,
    );
    return _persistSession(account: account, provider: AuthProvider.apple);
  }

  @override
  Future<UserAccount> signOutToGuest() async {
    final account = await _accounts.revertToGuest();
    await _sessions.clear();
    await _analytics.track(AnalyticsEvent.accountSignedOut);
    return account;
  }

  @override
  Future<AuthSession?> readSession() => _sessions.read();

  Future<({UserAccount account, AuthSession session})> _persistSession({
    required UserAccount account,
    required AuthProvider provider,
  }) async {
    final session = _sessions.mintLocal(
      accessToken: _ids.next(),
      refreshToken: _ids.next(),
      provider: provider,
      issuedAt: _clock.now(),
    );
    await _sessions.write(session);
    await _analytics.track(
      AnalyticsEvent.accountLinked,
      properties: {'provider': provider.name},
    );
    return (account: account, session: session);
  }
}
