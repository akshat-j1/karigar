import 'package:karigar/main.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('demo order is visible via Seller Studio and mode persists', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final store = MarketStore(preferences);
    await tester.binding.setSurfaceSize(const Size(430, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(KarigarApp(store: store));
<<<<<<< HEAD
    expect(find.text('Karigar'), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).title,
      'Karigar',
    );
    await tap(tester, find.text('I want to explore'));
    expect(find.text('Karigar'), findsOneWidget);
=======
    expect(find.text('Bol Dukaan'), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).title,
      'Bol Dukaan',
    );
    await tap(tester, find.text('I want to explore'));
    expect(find.text('Bol Dukaan'), findsOneWidget);
>>>>>>> origin/main
    await tap(tester, find.text('Clay diya set'));
    await tap(tester, find.text('Demo checkout'));
    await tap(tester, find.text('Place order'));
    expect(find.text('Demo order placed'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, find.text('Profile'));
    await tap(tester, find.text('Open Seller Studio'));
<<<<<<< HEAD
    expect(find.text('Karigar'), findsOneWidget);

    await tap(tester, find.byTooltip('Language'));
    await tap(tester, find.text('हिन्दी'));
    expect(find.text('कारीगर'), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).title,
      'कारीगर',
=======
    expect(find.text('Bol Dukaan'), findsOneWidget);

    await tap(tester, find.byTooltip('Language'));
    await tap(tester, find.text('हिन्दी'));
    expect(find.text('Bol Dukaan'), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).title,
      'Bol Dukaan',
>>>>>>> origin/main
    );
    await tap(tester, find.byTooltip('स्टूडियो से पूछें'));
    await tester.enterText(find.byType(TextField), 'आज कितने ऑर्डर आए?');
    await tap(tester, find.text('आगे बढ़ें'));
    expect(find.text('आज आपको 1 डेमो ऑर्डर मिले।'), findsOneWidget);

    final restored = MarketStore(preferences);
    expect(restored.experience, Experience.seller);
    expect(restored.hindi, isTrue);
    expect(restored.sellerOrders.single.item.productId, 'diyas');
  });
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
