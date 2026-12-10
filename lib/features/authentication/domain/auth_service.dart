import 'auth_session.dart';
import 'user_account.dart';

/// Signs in without blocking guest use of the app.
///
/// Email linking always works on-device. Google and Apple appear only when
/// configured via dart-defines and upgrade the same guest UUID row.
abstract interface class AuthService {
  Future<({UserAccount account, AuthSession session})> linkEmail({
    required String email,
    required String displayName,
  });

  Future<({UserAccount account, AuthSession session})> signInWithGoogle();

  Future<({UserAccount account, AuthSession session})> signInWithApple();

  Future<UserAccount> signOutToGuest();

  Future<AuthSession?> readSession();
}
