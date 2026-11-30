import 'dart:convert';

import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../contracts/product.dart';
import '../localization/language_capabilities.dart';
import '../localization/localized_labels.dart';

const cream = Color(0xfffbf3eb);
const paper = Color(0xfffffbf6);
const ink = Color(0xff241a16);
const muted = Color(0xff76645a);
const rust = Color(0xffa34425);
const rustDark = Color(0xff7f2e18);
const peach = Color(0xffffe4d6);
const sand = Color(0xfff4dfd0);
const sage = Color(0xffdce9d9);
const plum = Color(0xff514966);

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
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: paper,
      indicatorColor: peach,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: paper,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: const BorderSide(color: Color(0x12a34425)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: paper,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: const BorderSide(color: Color(0xffe8d8cc)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: const BorderSide(color: Color(0xffe8d8cc)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: const BorderSide(color: rust, width: 1.4),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: rust,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
    ),
    textTheme: base.textTheme
        .apply(bodyColor: ink, displayColor: ink)
        .copyWith(
          headlineLarge: base.textTheme.headlineLarge?.copyWith(
            fontFamily: 'serif',
            fontWeight: FontWeight.w700,
          ),
          headlineMedium: base.textTheme.headlineMedium?.copyWith(
            fontFamily: 'serif',
            fontWeight: FontWeight.w700,
          ),
          titleLarge: base.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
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
                  const BolDukaanMark(),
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
                  const BolDukaanMark(),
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

/// One visual bottom-navigation treatment shared by Buyer and Seller mode.
/// Four destinations sit around a larger, always-visible voice action.
class MarketBottomAction {
  const MarketBottomAction({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.onTap,
    this.selected = false,
    this.tooltip,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final VoidCallback onTap;
  final bool selected;
  final String? tooltip;
}

class MarketBottomBar extends StatelessWidget {
  const MarketBottomBar({
    super.key,
    required this.actions,
    required this.onVoice,
    required this.voiceTooltip,
    this.onVoiceLongPressStart,
    this.onVoiceLongPressEnd,
  }) : assert(actions.length == 4);

  final List<MarketBottomAction> actions;
  final VoidCallback onVoice;
  final String voiceTooltip;
  final VoidCallback? onVoiceLongPressStart;
  final VoidCallback? onVoiceLongPressEnd;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: paper.withValues(alpha: 0.98),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x18000000),
          blurRadius: 18,
          offset: Offset(0, -5),
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 3),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 7, 10, 3),
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              Expanded(child: _MarketNavItem(action: actions[0])),
              Expanded(child: _MarketNavItem(action: actions[1])),
              SizedBox(
                width: 70,
                child: Center(
                  child: Transform.translate(
                    offset: const Offset(0, -8),
                    child: Semantics(
                      button: true,
                      label: voiceTooltip,
                      child: Tooltip(
                        message: voiceTooltip,
                        triggerMode: onVoiceLongPressStart != null
                            ? TooltipTriggerMode.manual
                            : null,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onLongPressStart: onVoiceLongPressStart == null
                              ? null
                              : (_) => onVoiceLongPressStart!(),
                          onLongPressEnd: onVoiceLongPressEnd == null
                              ? null
                              : (_) => onVoiceLongPressEnd!(),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: onVoice,
                              customBorder: const CircleBorder(),
                              child: Container(
                                width: 66,
                                height: 66,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [Color(0xffd8754c), rustDark],
                                  ),
                                  border: Border.all(
                                    color: const Color(0xfffff7f0),
                                    width: 4,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x33873a21),
                                      blurRadius: 16,
                                      offset: Offset(0, 5),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.mic_rounded,
                                  color: Colors.white,
                                  size: 30,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(child: _MarketNavItem(action: actions[2])),
              Expanded(child: _MarketNavItem(action: actions[3])),
            ],
          ),
        ),
      ),
    ),
  );
}

class _MarketNavItem extends StatelessWidget {
  const _MarketNavItem({required this.action});

  final MarketBottomAction action;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: action.tooltip ?? action.label,
    child: InkWell(
      onTap: action.onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: motionDuration(context, const Duration(milliseconds: 180)),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: action.selected ? peach : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              action.selected ? action.selectedIcon : action.icon,
              size: 24,
              color: action.selected ? rustDark : ink,
            ),
            const SizedBox(height: 2),
            Text(
              action.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                height: 1.1,
                fontWeight: action.selected ? FontWeight.w800 : FontWeight.w500,
                color: action.selected ? rustDark : ink,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A small pot-shaped symbol that ties the marketplace identity to its craft.
class BolDukaanMark extends StatelessWidget {
  const BolDukaanMark({super.key, this.light = false, this.size = 42});

  final bool light;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _BolDukaanPotPainter(light: light)),
  );
}

class _BolDukaanPotPainter extends CustomPainter {
  const _BolDukaanPotPainter({required this.light});

  final bool light;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 42;
    canvas.save();
    canvas.scale(scale, size.height / 42);

    final body = Path()
      ..moveTo(12, 13)
      ..lineTo(30, 13)
      ..cubicTo(30, 19, 36, 23, 35, 29)
      ..cubicTo(34, 37, 8, 37, 7, 29)
      ..cubicTo(6, 23, 12, 19, 12, 13)
      ..close();
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: light
            ? [Colors.white, const Color(0xfff4ddd0)]
            : [const Color(0xffffa05f), const Color(0xffb34c27), rustDark],
      ).createShader(const Rect.fromLTWH(5, 12, 33, 26));
    canvas.drawPath(body, bodyPaint);

    final rimPaint = Paint()
      ..color = light ? Colors.white : const Color(0xffe8a06d);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(10, 10, 22, 6),
        const Radius.circular(3),
      ),
      rimPaint,
    );
    canvas.drawOval(
      const Rect.fromLTWH(12, 10, 18, 4),
      Paint()..color = light ? rustDark.withValues(alpha: 0.35) : rustDark,
    );

    final ornament = Paint()
      ..color = light
          ? rustDark.withValues(alpha: 0.55)
          : const Color(0xffffd6b6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round;
    final band = Path()
      ..moveTo(10, 25)
      ..quadraticBezierTo(21, 29, 32, 25);
    canvas.drawPath(band, ornament);
    canvas.drawCircle(
      const Offset(15, 29),
      1.05,
      Paint()..color = ornament.color,
    );
    canvas.drawCircle(
      const Offset(21, 30),
      1.05,
      Paint()..color = ornament.color,
    );
    canvas.drawCircle(
      const Offset(27, 29),
      1.05,
      Paint()..color = ornament.color,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BolDukaanPotPainter oldDelegate) =>
      oldDelegate.light != light;
}

/// A visual brand lock-up used by the two marketplace homes.
class BolDukaanBrand extends StatelessWidget {
  const BolDukaanBrand({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const BolDukaanMark(),
      const SizedBox(width: 9),
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppLocalizations.of(context)!.appTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: rustDark,
                fontFamily: 'serif',
                fontWeight: FontWeight.w800,
                height: 1.0,
              ),
            ),
            if (!compact)
              Text(
                AppLocalizations.of(context)!.buyerTagline,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: ink, fontSize: 11, height: 1.2),
              ),
          ],
        ),
      ),
    ],
  );
}
