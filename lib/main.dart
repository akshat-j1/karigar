import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/buyer.dart';
import 'src/design.dart';
import 'src/market.dart';
import 'src/seller.dart';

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
      title: brandName(store),
      theme: marketTheme(),
      locale: Locale(store.hindi ? 'hi' : 'en'),
      supportedLocales: const [Locale('en'), Locale('hi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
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
  Widget build(BuildContext context) => Scaffold(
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
                  brandName(store),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              LanguageMenu(store: store),
            ],
          ),
          const SizedBox(height: 24),
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: const AspectRatio(
              aspectRatio: 1.30,
              child: CraftPhoto('hero'),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            store.t(
              'Made by hand.\nFound by heart.',
              'हाथों से बना।\nदिल से चुना।',
            ),
            style: Theme.of(context).textTheme.headlineLarge
                ?.copyWith(fontFamily: 'serif', fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            store.t(
              'Discover independent makers or give your craft a home.',
              'कारीगरों से जुड़ें या अपनी कला की दुकान शुरू करें।',
            ),
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: muted),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => store.switchTo(Experience.buyer),
            icon: const Icon(Icons.explore_outlined),
            label: Text(
              store.t('I want to explore', 'मैं खरीदारी करना चाहता हूँ'),
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => store.switchTo(Experience.seller),
            icon: const Icon(Icons.storefront_outlined),
            label: Text(store.t('I want to sell', 'मैं बेचना चाहता हूँ')),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(
              store.t('Local demo', 'स्थानीय डेमो'),
              style: const TextStyle(color: muted),
            ),
          ),
        ],
      ),
    ),
  );
}
