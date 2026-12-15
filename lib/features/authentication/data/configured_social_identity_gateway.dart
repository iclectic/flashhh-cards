import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../app/configuration/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/account_validator.dart';
import '../domain/social_identity.dart';
import '../domain/user_account.dart';

/// Uses Google / Apple SDKs only when [AppConfig] opts them in.
final class ConfiguredSocialIdentityGateway implements SocialIdentityGateway {
  ConfiguredSocialIdentityGateway({required AppConfig config})
    : _config = config;

  final AppConfig _config;
  var _googleReady = false;

  @override
  bool get googleAvailable => _config.googleSignInConfigured;

  @override
  bool get appleAvailable => _config.appleSignInEnabled;

  @override
  Future<SocialIdentity> signInWithGoogle() async {
    if (!googleAvailable) {
      throw const AuthenticationException(
        message:
            'Google sign-in is not configured for this build. '
            'You can link an email on this device instead.',
      );
    }
    try {
      await _ensureGoogleInitialized();
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const AuthenticationException(
          message:
              'Google sign-in is not supported on this device. '
              'You can link an email on this device instead.',
        );
      }
      final account = await GoogleSignIn.instance.authenticate();
      final email = account.email.trim();
      final displayName = (account.displayName ?? '').trim().isEmpty
          ? (email.isEmpty ? 'Google learner' : email.split('@').first)
          : account.displayName!.trim();
      return SocialIdentity(
        provider: AuthProvider.google,
        email: email.isEmpty ? null : AccountValidator.email(email),
        displayName: AccountValidator.displayName(displayName),
        idToken: account.authentication.idToken,
      );
    } on AuthenticationException {
      rethrow;
    } on ValidationException {
      rethrow;
    } catch (error) {
      throw AuthenticationException(
        message: 'Google sign-in did not finish. Try again or link an email.',
        cause: error,
      );
    }
  }

  @override
  Future<SocialIdentity> signInWithApple() async {
    if (!appleAvailable) {
      throw const AuthenticationException(
        message:
            'Apple sign-in is not configured for this build. '
            'You can link an email on this device instead.',
      );
    }
    try {
      final available = await SignInWithApple.isAvailable();
      if (!available) {
        throw const AuthenticationException(
          message:
              'Apple sign-in is not available on this device. '
              'You can link an email on this device instead.',
        );
      }
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );
      final parts = [credential.givenName, credential.familyName]
          .whereType<String>()
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty);
      final composed = parts.join(' ');
      final email = credential.email?.trim();
      final displayName = composed.isNotEmpty
          ? composed
          : (email != null && email.isNotEmpty
                ? email.split('@').first
                : 'Apple learner');
      return SocialIdentity(
        provider: AuthProvider.apple,
        email: email == null || email.isEmpty
            ? null
            : AccountValidator.email(email),
        displayName: AccountValidator.displayName(displayName),
        idToken: credential.identityToken,
      );
    } on AuthenticationException {
      rethrow;
    } on ValidationException {
      rethrow;
    } catch (error) {
      throw AuthenticationException(
        message: 'Apple sign-in did not finish. Try again or link an email.',
        cause: error,
      );
    }
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleReady) {
      return;
    }
    await GoogleSignIn.instance.initialize(
      clientId: _config.googleSignInClientId,
      serverClientId: _config.googleSignInServerClientId.isEmpty
          ? null
          : _config.googleSignInServerClientId,
    );
    _googleReady = true;
    if (kDebugMode) {
      // Keep a breadcrumb without logging tokens.
      debugPrint('Google sign-in initialized for Flashhh.');
    }
  }
}

/// Test double / builds without provider SDKs wired.
final class UnavailableSocialIdentityGateway implements SocialIdentityGateway {
  const UnavailableSocialIdentityGateway();

  @override
  bool get googleAvailable => false;

  @override
  bool get appleAvailable => false;

  @override
  Future<SocialIdentity> signInWithGoogle() {
    throw const AuthenticationException(
      message:
          'Google sign-in needs the Flashhh account service. '
          'You can link an email on this device for now.',
    );
  }

  @override
  Future<SocialIdentity> signInWithApple() {
    throw const AuthenticationException(
      message:
          'Apple sign-in needs the Flashhh account service. '
          'You can link an email on this device for now.',
    );
  }
}
