import 'dart:async';

import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';
import 'seed_data.dart';

/// Local demo implementation of [AuthRepository].
class LocalAuthRepository implements AuthRepository {
  LocalAuthRepository({UserAccount initialUser = demoBuyerAccount})
    : _currentUser = initialUser;

  final _controller = StreamController<UserAccount?>.broadcast();
  UserAccount? _currentUser;

  @override
  UserAccount? get currentUser => _currentUser;

  @override
  Stream<UserAccount?> watchAuthState() => _controller.stream;

  @override
  Future<UserAccount?> signUp(String email, String password) async =>
      throw UnsupportedError('Email authentication requires Supabase');

  @override
  Future<UserAccount> signIn(String email, String password) async =>
      throw UnsupportedError('Email authentication requires Supabase');

  @override
  Future<UserAccount> signInDemo({UserRole role = UserRole.buyer}) async {
    final roles = role == UserRole.seller
        ? const {UserRole.buyer, UserRole.seller}
        : const {UserRole.buyer};
    _currentUser = (_currentUser ?? demoBuyerAccount).copyWith(
      roles: roles,
      authStatus: AuthStatus.demo,
      isDemo: true,
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }

  @override
  Future<UserAccount> updateLanguagePreference(String languageCode) async {
    final user = (_currentUser ?? demoBuyerAccount).copyWith(
      preferredLanguage: languageCode,
    );
    _currentUser = user;
    _controller.add(user);
    return user;
  }
}
