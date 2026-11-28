import 'dart:convert';

import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../contracts/product.dart';
import '../localization/language_capabilities.dart';

const cream = Color(0xfffaf3e9);
const paper = Color(0xfffffbf5);
const ink = Color(0xff292019);
const muted = Color(0xff67574c);
const rust = Color(0xff9d3e24);
const sand = Color(0xfff3dfcf);
const sage = Color(0xffdae4d7);

/// Consistent layout spacing tokens.
abstract final class AppSpacing {
  static const double xs = 6;
  static const double sm = 10;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
}

/// Consistent corner radius tokens.
abstract final class AppRadii {
  static const double card = 18;
  static const double metric = 20;
  static const double feature = 24;
  static const double hero = 28;
}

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
        borderRadius: BorderRadius.circular(AppRadii.feature),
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

class ListingPhoto extends StatelessWidget {
  const ListingPhoto(this.product, {super.key});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final media = product.media.firstOrNull;
    if (media == null && product.photo.isEmpty) {
      return const ColoredBox(
        color: sand,
        child: Center(child: Icon(Icons.image_outlined, color: muted)),
      );
    }
    return MediaAttachmentView(
      media ??
          ProductMedia(
            id: '${product.id}_primary',
            productId: product.id,
            urlOrAsset: product.photo,
            isLocalAsset: true,
            aspectRatio: product.ratio,
          ),
    );
  }
}

/// Shared image renderer for local demo assets, data URIs, and signed URLs.
class MediaAttachmentView extends StatelessWidget {
  const MediaAttachmentView(this.media, {super.key, this.alignment});

  final ProductMedia media;
  final Alignment? alignment;

  @override
  Widget build(BuildContext context) {
    if (media.isLocalAsset) {
      if (media.urlOrAsset.isEmpty) {
        return const ColoredBox(
          color: sand,
          child: Center(child: Icon(Icons.image_outlined, color: muted)),
        );
      }
      return CraftPhoto(
        media.urlOrAsset,
        alignment: alignment ?? Alignment.center,
      );
    }
    if (media.urlOrAsset.startsWith('data:image/jpeg;base64,')) {
      return Image.memory(
        base64Decode(media.urlOrAsset.split(',').last),
        fit: BoxFit.cover,
        semanticLabel: media.altTextEn,
      );
    }
    return Image.network(
      media.urlOrAsset,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : const ColoredBox(
              color: sand,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
      errorBuilder: (context, error, stackTrace) => const ColoredBox(
        color: sand,
        child: Center(child: Icon(Icons.image_outlined, color: muted)),
      ),
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/brand/karigar_mark.png',
    width: 42,
    height: 42,
    excludeFromSemantics: true,
  );
}

class LanguageMenu extends StatelessWidget {
  const LanguageMenu({
    super.key,
    required this.hindi,
    required this.onSelected,
  });

  final bool hindi;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PopupMenuButton<bool>(
      tooltip: l10n.languageLabel,
      initialValue: hindi,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final option in LanguageCapabilities.uiSelectable)
          PopupMenuItem(
            value: option.code == 'hi',
            child: Text(option.nativeName),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.translate, size: 17),
            const SizedBox(width: 6),
            Text(hindi ? l10n.hindiLabel : l10n.englishLabel),
            const Icon(Icons.expand_more, size: 17),
          ],
        ),
      ),
    );
  }
}

class AppLoadingView extends StatelessWidget {
  const AppLoadingView({super.key, this.label});
  final String? label;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          if (label != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(label!, textAlign: TextAlign.center),
          ],
        ],
      ),
    ),
  );
}

class AppEmptyState extends StatelessWidget {
  const AppEmptyState({super.key, required this.message, this.icon});
  final String message;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(30),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 32, color: muted),
            const SizedBox(height: AppSpacing.sm),
          ],
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

class AppErrorState extends StatelessWidget {
  const AppErrorState({
    super.key,
    required this.message,
    this.onRetry,
    this.retryLabel,
  });
  final String message;
  final VoidCallback? onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.xl),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 32, color: rust),
          const SizedBox(height: AppSpacing.sm),
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null && retryLabel != null) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(onPressed: onRetry, child: Text(retryLabel!)),
          ],
        ],
      ),
    ),
  );
}
