import 'user_account.dart';

/// Identity returned by a platform social sign-in SDK.
final class SocialIdentity {
  const SocialIdentity({
    required this.provider,
    required this.displayName,
    this.email,
    this.idToken,
  });

  final AuthProvider provider;
  final String displayName;
  final String? email;
  final String? idToken;
}

/// Platform Google / Apple adapters. Absent config → buttons stay hidden.
abstract interface class SocialIdentityGateway {
  bool get googleAvailable;

  bool get appleAvailable;

  Future<SocialIdentity> signInWithGoogle();

  Future<SocialIdentity> signInWithApple();
}
