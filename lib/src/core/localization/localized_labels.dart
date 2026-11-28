import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../contracts/contracts.dart';

String categoryLabel(AppLocalizations l10n, Category category) =>
    switch (category) {
      Category.pottery => l10n.categoryPottery,
      Category.textiles => l10n.categoryTextiles,
      Category.decor => l10n.categoryDecor,
    };

String? localizedAltText(
  BuildContext context,
  ProductMedia media, {
  String? fallbackLabel,
}) {
  final code = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
  final primary = code == 'hi' ? media.altTextHi : media.altTextEn;
  if (primary != null && primary.trim().isNotEmpty) return primary.trim();
  final secondary = media.altTextEn ?? media.altTextHi;
  if (secondary != null && secondary.trim().isNotEmpty) {
    return secondary.trim();
  }
  return fallbackLabel;
}

String localizedErrorMessage(
  AppLocalizations l10n,
  Object error, {
  bool isDemo = true,
}) {
  final raw = error.toString().toLowerCase();
  if (raw.contains('insufficient stock')) return l10n.cartStockLimitReached;
  if (raw.contains('product unavailable') ||
      raw.contains('shop unavailable') ||
      raw.contains('not available')) {
    return l10n.itemUnavailableError;
  }
  if (raw.contains('sign in')) return l10n.signInRequiredError;
  if (raw.contains('upload budget') ||
      raw.contains('unsupported photo') ||
      raw.contains('jpeg, png or webp')) {
    return l10n.photoUnavailable;
  }
  return isDemo ? l10n.orderSaveError : l10n.toolsError;
}
