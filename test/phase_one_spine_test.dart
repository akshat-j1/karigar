import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/features/backend/local/local_auth_repository.dart';
import 'package:karigar/src/features/backend/local/local_cart_repository.dart';
import 'package:karigar/src/features/backend/local/local_catalog_repository.dart';
import 'package:karigar/src/features/backend/local/local_order_repository.dart';
import 'package:karigar/src/features/backend/local/local_seller_repository.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuth extends LocalAuthRepository {
  UserAccount? account;
  bool requireEmailConfirmation = false;
  final _events = StreamController<UserAccount?>.broadcast();

  @override
  UserAccount? get currentUser => account;

  @override
  Stream<UserAccount?> watchAuthState() => _events.stream;

  @override
  Future<UserAccount?> signUp(String email, String password) async =>
      requireEmailConfirmation ? null : signIn(email, password);

  @override
  Future<UserAccount> signIn(String email, String password) async {
    account = UserAccount(
      id: email,
      displayName: email,
      email: email,
      authStatus: AuthStatus.authenticated,
      isDemo: false,
    );
    _events.add(account);
    return account!;
  }

  @override
  Future<void> signOut() async {
    account = null;
    _events.add(null);
  }

  @override
  Future<UserAccount> updateLanguagePreference(String languageCode) async =>
      account = account!.copyWith(preferredLanguage: languageCode);
}

class _FakeSellers extends LocalSellerRepository {
  _FakeSellers() : super(initialShops: []);

  @override
  Future<SellerShop> upsertShopProfile(SellerShop shop) =>
      super.upsertShopProfile(
        shop.id.isEmpty ? shop.copyWith(id: 'shop/${shop.ownerUserId}') : shop,
      );
}

Future<void> _tap(WidgetTester tester, String text) async {
  final finder = find.text(text).hitTestable();
  if (finder.evaluate().isEmpty) {
    await tester.ensureVisible(find.text(text).last);
  }
  await tester.tap(finder.last);
  await tester.pumpAndSettle();
}

Future<void> _emailAndPassword(WidgetTester tester, String email) async {
  await tester.enterText(find.byType(TextFormField).at(0), email);
  await tester.enterText(find.byType(TextFormField).at(1), 'test-password');
}

void main() {
  testWidgets('email confirmation, demo entry, session restore and sign out', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final auth = _FakeAuth()..requireEmailConfirmation = true;
    var selectedDemo = false;
    MarketStore makeStore() {
      final store = MarketStore(
        preferences,
        isDemo: false,
        authRepository: auth,
        sellerRepository: _FakeSellers(),
        catalogRepository: LocalCatalogRepository(initialProducts: []),
        orderRepository: LocalOrderRepository(preferences),
        cartRepository: LocalCartRepository(),
      );
      addTearDown(store.dispose);
      return store;
    }

    final first = makeStore();
    await tester.pumpWidget(
      KarigarApp(store: first, onContinueInDemo: () => selectedDemo = true),
    );
    await _tap(tester, 'Continue in demo mode');
    expect(selectedDemo, isTrue);
    await _emailAndPassword(tester, 'user@example.test');
    await _tap(tester, 'Sign up');
    expect(
      find.text('Check your email to confirm your account, then sign in.'),
      findsOneWidget,
    );
    await _tap(tester, 'Sign in');
    await first.setLanguage(true);
    await first.switchTo(Experience.seller);

    final restored = makeStore();
    await tester.pumpWidget(
      KarigarApp(key: const ValueKey('restored'), store: restored),
    );
    await tester.pumpAndSettle();
    expect(restored.languageCode, 'hi');
    expect(restored.homeExperience, Experience.seller);
    expect(restored.currentUser?.email, 'user@example.test');
    await _tap(tester, 'दुकान');
    await _tap(tester, 'साइन आउट करें');
    expect(find.text('साइन इन करें'), findsOneWidget);
    expect(restored.currentUser, isNull);
  });
}
