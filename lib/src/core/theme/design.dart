import 'dart:convert';

import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../contracts/product.dart';
import '../localization/language_capabilities.dart';
import '../localization/localized_labels.dart';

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

/// Returns [Duration.zero] when the platform or accessibility settings request
/// reduced motion (`MediaQuery.disableAnimationsOf(context)`).
Duration motionDuration(
  BuildContext context, [
  Duration normal = const Duration(milliseconds: 220),
]) => MediaQuery.disableAnimationsOf(context) ? Duration.zero : normal;

/// Builds a subtle fade-and-slide route transition that honors reduced-motion.
Route<T> adaptiveMarketRoute<T>(BuildContext context, WidgetBuilder builder) {
  final reducedMotion = MediaQuery.disableAnimationsOf(context);
  return PageRouteBuilder<T>(
    pageBuilder: (routeContext, animation, secondaryAnimation) =>
        builder(routeContext),
    transitionDuration: reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 240),
    reverseTransitionDuration: reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 200),
    transitionsBuilder: (routeContext, animation, secondaryAnimation, child) {
      if (reducedMotion) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.03),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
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

int? _boundedCacheWidth(BuildContext context, double logicalWidth) {
  if (!logicalWidth.isFinite || logicalWidth <= 0) return null;
  final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0);
  return (logicalWidth * dpr).round().clamp(64, 1280);
}

int _defaultCacheWidth(BuildContext context, double? maxLogicalWidth) =>
    _boundedCacheWidth(
      context,
      maxLogicalWidth ?? MediaQuery.sizeOf(context).width.clamp(160.0, 980.0),
    )!;

class CraftPhoto extends StatelessWidget {
  const CraftPhoto(
    this.name, {
    super.key,
    this.alignment = Alignment.center,
    this.semanticLabel,
    this.cacheWidth,
    this.maxLogicalWidth,
  });

  final String name;
  final Alignment alignment;
  final String? semanticLabel;
  final int? cacheWidth;
  final double? maxLogicalWidth;

  @override
  Widget build(BuildContext context) {
    final decodedWidth =
        cacheWidth ?? _defaultCacheWidth(context, maxLogicalWidth);
    return Image.asset(
      'assets/images/$name.jpg',
      fit: BoxFit.cover,
      alignment: alignment,
      cacheWidth: decodedWidth,
      semanticLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
      errorBuilder: (context, error, stackTrace) => const ColoredBox(
        color: sand,
        child: Center(
          child: Icon(Icons.image_outlined, color: muted, size: 32),
        ),
      ),
    );
  }
}

class ListingPhoto extends StatelessWidget {
  const ListingPhoto(
    this.product, {
    super.key,
    this.semanticLabel,
    this.maxLogicalWidth,
  });

  final Product product;
  final String? semanticLabel;
  final double? maxLogicalWidth;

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
      fallbackAltText: semanticLabel,
      maxLogicalWidth: maxLogicalWidth,
    );
  }
}

/// Shared image renderer for local demo assets, data URIs, and signed URLs.
class MediaAttachmentView extends StatelessWidget {
  const MediaAttachmentView(
    this.media, {
    super.key,
    this.alignment,
    this.fallbackAltText,
    this.maxLogicalWidth,
  });

  final ProductMedia media;
  final Alignment? alignment;
  final String? fallbackAltText;
  final double? maxLogicalWidth;

  @override
  Widget build(BuildContext context) {
    final altText = localizedAltText(
      context,
      media,
      fallbackLabel: fallbackAltText,
    );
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
        semanticLabel: altText,
        maxLogicalWidth: maxLogicalWidth,
      );
    }
    final decodedWidth = _defaultCacheWidth(context, maxLogicalWidth);
    if (media.urlOrAsset.startsWith('data:image/jpeg;base64,')) {
      return Image.memory(
        base64Decode(media.urlOrAsset.split(',').last),
        fit: BoxFit.cover,
        cacheWidth: decodedWidth,
        semanticLabel: altText,
        excludeFromSemantics: altText == null,
      );
    }
    return Image.network(
      media.urlOrAsset,
      fit: BoxFit.cover,
      cacheWidth: decodedWidth,
      semanticLabel: altText,
      excludeFromSemantics: altText == null,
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
  Widget build(BuildContext context) {
    final decodedWidth = _boundedCacheWidth(context, 42);
    return Image.asset(
      'assets/brand/karigar_mark.png',
      width: 42,
      height: 42,
      cacheWidth: decodedWidth,
      cacheHeight: decodedWidth,
      excludeFromSemantics: true,
    );
  }
}

/// Responsive header shared by buyer and seller home screens so actions wrap
/// cleanly at narrow widths or 2.0x text scaling without horizontal overflow.
class MarketBrandHeader extends StatelessWidget {
  const MarketBrandHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.actions,
    this.badge,
  });

  final String title;
  final String subtitle;
  final List<Widget> actions;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final brandTitle = Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontFamily: 'serif', fontWeight: FontWeight.bold),
        ),
        if (badge != null) Text(badge!),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final compactHeader =
            constraints.maxWidth < 460 &&
            MediaQuery.textScalerOf(context).scale(1) >= 1.25;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (compactHeader) ...[
              Row(
                children: [
                  const BrandMark(),
                  const SizedBox(width: 10),
                  Expanded(child: brandTitle),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: actions,
              ),
            ] else
              Row(
                children: [
                  const BrandMark(),
                  const SizedBox(width: 10),
                  Expanded(child: brandTitle),
                  ...actions,
                ],
              ),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(color: muted)),
          ],
        );
      },
    );
  }
}

class LanguageMenu extends StatelessWidget {
  const LanguageMenu({
    super.key,
    required this.languageCode,
    required this.onSelected,
    this.compact,
  });

  final String languageCode;
  final ValueChanged<String> onSelected;
  final bool? compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currentOption = LanguageCapabilities.optionFor(languageCode);
    final useCompact =
        compact ??
        (MediaQuery.sizeOf(context).width < 460 &&
            MediaQuery.textScalerOf(context).scale(1) >= 1.25);
    final label = useCompact
        ? currentOption.code.toUpperCase()
        : currentOption.nativeName;
    return PopupMenuButton<String>(
      tooltip: l10n.languageLabel,
      initialValue: currentOption.code,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final option in LanguageCapabilities.uiSelectable)
          PopupMenuItem(value: option.code, child: Text(option.nativeName)),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: kMinInteractiveDimension,
          minHeight: kMinInteractiveDimension,
        ),
        child: Center(
          widthFactor: 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.translate, size: 17),
                const SizedBox(width: 6),
                Text(label),
                const Icon(Icons.expand_more, size: 17),
              ],
            ),
          ),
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
