import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/core/contracts/contracts.dart';
import 'src/core/localization/language_capabilities.dart';
import 'src/core/market_store.dart';
import 'src/core/theme/design.dart';
import 'src/features/buyer/buyer_home.dart';
import 'src/features/seller/seller_home.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = MarketStore(await SharedPreferences.getInstance());
  runApp(KarigarApp(store: store));
}

class KarigarApp extends StatelessWidget {
  const KarigarApp({super.key, required this.store});
  final MarketStore store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      title: store.t('Karigar', 'कारीगर'),
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      theme: marketTheme(),
      locale: store.locale,
      supportedLocales: LanguageCapabilities.supportedUiLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      localeResolutionCallback: (locale, supportedLocales) =>
          LanguageCapabilities.resolveSupportedLocale(locale?.languageCode),
      home: switch (store.experience) {
        Experience.buyer => BuyerHome(store: store),
        Experience.seller => SellerHome(store: store),
        null => Welcome(store: store),
      },
    ),
  );
}

class Welcome extends StatelessWidget {
  const Welcome({super.key, required this.store});
  final MarketStore store;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            Row(
              children: [
                const BrandMark(),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.appTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                LanguageMenu(hindi: store.hindi, onSelected: store.setLanguage),
              ],
            ),
            const SizedBox(height: 24),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.hero),
              child: const AspectRatio(
                aspectRatio: 1.30,
                child: CraftPhoto('hero'),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              l10n.welcomeHeadline,
              style: Theme.of(context).textTheme.headlineLarge
                  ?.copyWith(fontFamily: 'serif', fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.welcomeSubtitle,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: muted),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => store.switchTo(Experience.buyer),
              icon: const Icon(Icons.explore_outlined),
              label: Text(l10n.exploreButton),
            ),
            OutlinedButton.icon(
              onPressed: () => store.switchTo(Experience.seller),
              icon: const Icon(Icons.storefront_outlined),
              label: Text(l10n.sellButton),
            ),
            const SizedBox(height: 10),
            if (store.isDemo)
              Center(
                child: Text(
                  l10n.localDemoLabel,
                  style: const TextStyle(color: muted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
