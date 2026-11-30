import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/core/config/app_config.dart';
import 'package:karigar/src/features/buyer/buyer_home.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('failed hosted initialization opens the labelled local demo', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await runKarigar(
      config: const AppConfig(
        supabaseUrl: 'https://fixture.example.test',
        supabaseAnonKey: 'public-fixture',
      ),
      connectBackend: (_) async {
        throw StateError('Synthetic startup failure');
      },
    );
    await tester.pumpAndSettle();
    final home = tester.widget<BuyerHome>(find.byType(BuyerHome));
    expect(home.store.isDemo, isTrue);
    expect(home.store.publicCatalog, isNotEmpty);
  });
  test('missing, blank and template values select demo', () {
    for (final values in [
      ('', ''),
      ('https://configured.example', ' '),
      ('', 'public-client-key'),
      ('https://YOUR-PROJECT-REF.supabase.co', 'public-client-key'),
      ('https://configured.example', 'YOUR-ANON-PUBLIC-KEY'),
    ]) {
      expect(
        AppConfig(supabaseUrl: values.$1, supabaseAnonKey: values.$2).isDemo,
        isTrue,
      );
    }
  });

  test('configured URL and public client key select Supabase', () {
    expect(
      const AppConfig(
        supabaseUrl: 'https://configured.example',
        supabaseAnonKey: 'public-client-key',
      ).isDemo,
      isFalse,
    );
  });
}
