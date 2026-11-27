import 'package:material_ui/material_ui.dart';

import 'market.dart';

const cream = Color(0xfffaf3e9);
const paper = Color(0xfffffbf5);
const ink = Color(0xff292019);
const muted = Color(0xff67574c);
const rust = Color(0xff9d3e24);
const sand = Color(0xfff3dfcf);
const sage = Color(0xffdae4d7);

ThemeData marketTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: rust).copyWith(
      primary: rust,
      onPrimary: Colors.white,
      surface: paper,
      onSurface: ink,
      secondaryContainer: sand,
      onSecondaryContainer: ink,
    ),
    scaffoldBackgroundColor: cream,
  );
  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: cream,
      foregroundColor: ink,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: paper,
      indicatorColor: sand,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: paper,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide.none,
      ),
    ),
    textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
  );
}

class CraftPhoto extends StatelessWidget {
  const CraftPhoto(this.name, {super.key, this.alignment = Alignment.center});

  final String name;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/$name.jpg',
    fit: BoxFit.cover,
    alignment: alignment,
    errorBuilder: (context, error, stackTrace) => const ColoredBox(
      color: sand,
      child: Center(child: Icon(Icons.image_outlined, color: muted, size: 32)),
    ),
  );
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 42,
    decoration: BoxDecoration(
      color: sand,
      borderRadius: BorderRadius.circular(14),
    ),
    child: const Icon(Icons.grass_rounded, color: rust, size: 25),
  );
}

class LanguageMenu extends StatelessWidget {
  const LanguageMenu({super.key, required this.store});
  final MarketStore store;

  @override
  Widget build(BuildContext context) => PopupMenuButton<bool>(
    tooltip: store.t('Language', 'भाषा'),
    initialValue: store.hindi,
    onSelected: store.setLanguage,
    itemBuilder: (context) => const [
      PopupMenuItem(value: false, child: Text('English')),
      PopupMenuItem(value: true, child: Text('हिन्दी')),
    ],
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.translate, size: 17),
          const SizedBox(width: 6),
          Text(store.t('English', 'हिन्दी')),
          const Icon(Icons.expand_more, size: 17),
        ],
      ),
    ),
  );
}
