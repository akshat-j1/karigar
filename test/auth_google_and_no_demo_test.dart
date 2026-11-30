import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:karigar/src/core/contracts/contracts.dart';
import 'package:karigar/src/core/market_store.dart';
import 'package:karigar/src/core/repositories/repositories.dart';
import 'package:karigar/src/features/auth/email_auth_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeGoogleAuthRepo implements AuthRepository, GoogleSignInAuth {
  bool googleSignInCalled = false;

  @override
  UserAccount? get currentUser => null;

  @override
  Stream<UserAccount?> watchAuthState() => const Stream.empty();

  @override
  Future<UserAccount?> signUp(String email, String password) async => null;

  @override
  Future<UserAccount> signIn(String email, String password) async =>
      throw UnimplementedError();

  @override
  Future<UserAccount> signInDemo({UserRole role = UserRole.buyer}) async =>
      throw UnsupportedError('Demo disabled');

  @override
  Future<bool> signInWithGoogle() async {
    googleSignInCalled = true;
    return true;
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<UserAccount> updateLanguagePreference(String languageCode) async =>
      throw UnimplementedError();
}

void main() {
  testWidgets(
    'EmailAuthPage shows Google sign-in and has no demo mode button',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final auth = _FakeGoogleAuthRepo();
      final store = MarketStore(
        prefs,
        isDemo: false,
        authRepository: auth,
      );
      addTearDown(store.dispose);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: EmailAuthPage(store: store),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Continue in demo mode'), findsNothing);
      expect(find.text('Continue with Google'), findsOneWidget);

      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();

      expect(auth.googleSignInCalled, isTrue);
    },
  );
}
