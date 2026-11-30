import '../contracts/contracts.dart';

abstract interface class AccountProfileReader {
  Future<void> refreshAccountProfile();
}

/// Optional capability for OAuth sign-in with Google.
abstract interface class GoogleSignInAuth {
  Future<bool> signInWithGoogle();
}

/// Boundary for user authentication and profile preferences.
///
/// Local demo implementations can be replaced by Supabase Auth without
/// changing buyer or seller UI screens.
abstract class AuthRepository {
  UserAccount? get currentUser;
  Stream<UserAccount?> watchAuthState();
  Future<UserAccount?> signUp(String email, String password);
  Future<UserAccount> signIn(String email, String password);
  Future<UserAccount> signInDemo({UserRole role = UserRole.buyer});
  Future<void> signOut();
  Future<UserAccount> updateLanguagePreference(String languageCode);
}
