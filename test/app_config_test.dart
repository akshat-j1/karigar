import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/src/core/config/app_config.dart';

void main() {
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
