import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:karigar/src/core/contracts/contracts.dart';
import 'package:karigar/src/core/localization/localized_labels.dart';
import 'package:karigar/src/core/localization/order_status_label.dart';
import 'package:karigar/src/core/theme/design.dart';
import 'package:material_ui/material_ui.dart';

Map<String, String> _readArbMessages(String path) {
  final raw = jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  return {
    for (final entry in raw.entries)
      if (!entry.key.startsWith('@')) entry.key: entry.value as String,
  };
}

Set<String> _extractPlaceholders(String pattern) {
  final names = <String>{};
  for (final m in RegExp(r'\{([a-zA-Z0-9_]+)\s*,').allMatches(pattern)) {
    names.add(m.group(1)!);
  }
  for (final m in RegExp(r'\{([a-zA-Z0-9_]+)\}').allMatches(pattern)) {
    names.add(m.group(1)!);
  }
  return names;
}

void main() {
  test('English, Hindi, and Marathi ARB files maintain strict key and placeholder parity', () {
    final en = _readArbMessages('lib/l10n/app_en.arb');
    final targets = {
      'app_hi.arb': _readArbMessages('lib/l10n/app_hi.arb'),
      'app_mr.arb': _readArbMessages('lib/l10n/app_mr.arb'),
    };

    for (final entry in targets.entries) {
      final name = entry.key;
      final localeMap = entry.value;
      final missing = en.keys.toSet().difference(localeMap.keys.toSet());
      final extra = localeMap.keys.toSet().difference(en.keys.toSet());
      expect(missing, isEmpty, reason: 'Keys missing from $name');
      expect(extra, isEmpty, reason: 'Orphan keys in $name');

      for (final key in en.keys) {
        expect(en[key]!.trim(), isNotEmpty, reason: 'Blank EN key: $key');
        expect(
          localeMap[key]!.trim(),
          isNotEmpty,
          reason: 'Blank $name key: $key',
        );
        expect(
          _extractPlaceholders(localeMap[key]!),
          equals(_extractPlaceholders(en[key]!)),
          reason: 'Placeholder mismatch for $name key: $key',
        );
      }
    }
  });

  test('UI screens have no inline literal store.t(...) chrome strings', () {
    final uiFiles = <File>[
      File('lib/main.dart'),
      ...Directory('lib/src/features/auth')
          .listSync(recursive: true)
          .whereType<File>(),
      ...Directory('lib/src/features/buyer')
          .listSync(recursive: true)
          .whereType<File>(),
      ...Directory('lib/src/features/seller')
          .listSync(recursive: true)
          .whereType<File>(),
    ].where((file) => file.path.endsWith('.dart'));

    final literalInlinePattern = RegExp(
      r'''(?:store\.t|localize)\(\s*['"][^'"]+['"]\s*,\s*['"][^'"]+['"]\s*\)''',
    );
    for (final file in uiFiles) {
      final contents = file.readAsStringSync();
      expect(
        literalInlinePattern.hasMatch(contents),
        isFalse,
        reason: 'Found inline literal store.t/localize string in ${file.path}',
      );
    }
  });

  testWidgets(
    'categoryLabel, orderStatusLabel, localizedErrorMessage, and MediaAttachmentView localize cleanly',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('hi'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              final l10n = AppLocalizations.of(context)!;
              const media = ProductMedia(
                id: 'm1',
                productId: 'p1',
                urlOrAsset: 'diyas',
                isLocalAsset: true,
                altTextEn: 'Terracotta lamp',
                altTextHi: 'मिट्टी का दीया',
              );
              return Scaffold(
                body: Column(
                  children: [
                    Text(categoryLabel(l10n, Category.pottery)),
                    Text(orderStatusLabel(l10n, OrderStatus.confirmed)),
                    Text(
                      localizedErrorMessage(
                        l10n,
                        StateError('Product unavailable'),
                        isDemo: false,
                      ),
                    ),
                    Text(
                      localizedErrorMessage(
                        l10n,
                        StateError('Sign in to continue'),
                      ),
                    ),
                    const SizedBox(
                      width: 60,
                      height: 60,
                      child: MediaAttachmentView(media),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      expect(find.text('मिट्टी के बर्तन'), findsOneWidget);
      expect(find.text('पुष्टि हुई'), findsOneWidget);
      expect(
        find.text('यह शिल्प अभी उपलब्ध नहीं है या स्टॉक समाप्त हो गया है।'),
        findsOneWidget,
      );
      expect(find.text('आगे बढ़ने के लिए कृपया साइन इन करें।'), findsOneWidget);
      expect(find.bySemanticsLabel('मिट्टी का दीया'), findsOneWidget);
    },
  );
}
