import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';
import 'row_mappers.dart';

class SupabaseAuthRepository
    implements AuthRepository, AccountProfileReader, GoogleSignInAuth {
  SupabaseAuthRepository(this._client);

  final sb.SupabaseClient _client;
  UserAccount? _profile;

  @override
  Future<void> refreshAccountProfile() async {
    final user = currentUser;
    if (user == null) return;
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .single();
    if (currentUser?.id == user.id) {
      _profile = accountFromRow(user.id, email: user.email, profile: row);
    }
  }

  @override
  UserAccount? get currentUser {
    final user = _client.auth.currentSession?.user;
    if (user == null) return null;
    return _profile?.id == user.id
        ? _profile
        : accountFromRow(user.id, email: user.email);
  }

  @override
  Stream<UserAccount?> watchAuthState() =>
      _client.auth.onAuthStateChange.map((event) {
        final user = event.session?.user;
        if (user?.id != _profile?.id) _profile = null;
        return currentUser;
      });

  @override
  Future<UserAccount?> signUp(String email, String password) async {
    await _client.auth.signUp(email: email, password: password);
    return currentUser;
  }

  @override
  Future<UserAccount> signIn(String email, String password) async {
    await _client.auth.signInWithPassword(email: email, password: password);
    return currentUser!;
  }

  @override
  Future<bool> signInWithGoogle() => _client.auth.signInWithOAuth(
    sb.OAuthProvider.google,
    redirectTo: kIsWeb
        ? Uri.base.origin
        : 'com.karigar.teammate://login-callback/',
  );

  @override
  Future<UserAccount> signInDemo({UserRole role = UserRole.buyer}) async =>
      throw UnsupportedError('Demo uses a separate session');

  @override
  Future<void> signOut() => _client.auth.signOut(scope: sb.SignOutScope.local);

  @override
  Future<UserAccount> updateLanguagePreference(String languageCode) async {
    final user = currentUser!;
    final row = await _client
        .from('profiles')
        .update({'preferred_language': languageCode})
        .eq('id', user.id)
        .select()
        .single();
    final profile = accountFromRow(user.id, email: user.email, profile: row);
    if (currentUser?.id == user.id) _profile = profile;
    return profile;
  }
}
