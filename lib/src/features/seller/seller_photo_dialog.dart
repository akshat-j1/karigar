import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/contracts/prepared_photo.dart';
import '../../core/market_store.dart';
import '../../core/photos/photo_preparation.dart';

Future<void> showSellerPhoto(
  BuildContext context,
  MarketStore store,
  Product product,
) => showDialog<void>(
  context: context,
  builder: (_) => _SellerPhoto(store, product),
);

class _SellerPhoto extends StatefulWidget {
  const _SellerPhoto(this.store, this.product);
  final MarketStore store;
  final Product product;
  @override
  State<_SellerPhoto> createState() => _SellerPhotoState();
}

class _SellerPhotoState extends State<_SellerPhoto> {
  PreparedPhoto? _photo;
  bool _busy = false;
  bool _failed = false;

  Future<void> _pick(ImageSource source) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final picker = ImagePicker();
      Future<XFile?> pick(ImageSource choice) => picker.pickImage(
        source: choice,
        maxWidth: 2400,
        maxHeight: 2400,
        requestFullMetadata: false,
      );
      XFile? picked;
      try {
        picked = await pick(source);
      } on PlatformException catch (error) {
        if (source != ImageSource.camera ||
            !(error.code.startsWith('camera_access_') ||
                error.code == 'no_available_camera')) {
          rethrow;
        }
        if (!mounted) return;
        picked = await pick(ImageSource.gallery);
      }
      if (picked == null) return;
      final photo = await prepareProductPhoto(await picked.readAsBytes());
      if (mounted) setState(() => _photo = photo);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _upload(PreparedPhoto photo) async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await widget.store.uploadProductPhoto(widget.product, photo);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final photo = _photo;
    return AlertDialog(
      title: Text(l10n.productPhoto),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (photo != null) ...[
              Image.memory(photo.jpeg, height: 180, fit: BoxFit.contain),
              if (photo.report.isAcceptable) Text(l10n.photoReady),
              for (final issue in photo.report.issues)
                Text(switch (issue) {
                  PhotoIssue.tooDark => l10n.photoTooDark,
                  PhotoIssue.tooBright => l10n.photoTooBright,
                  PhotoIssue.blurry => l10n.photoBlurry,
                  PhotoIssue.tooSmall => l10n.photoTooSmall,
                  PhotoIssue.flat => l10n.photoFlat,
                }),
            ],
            if (_failed) Text(l10n.photoUnavailable),
            if (_busy) const LinearProgressIndicator(),
            OutlinedButton(
              onPressed: _busy ? null : () => _pick(ImageSource.camera),
              child: Text(l10n.takePhoto),
            ),
            OutlinedButton(
              onPressed: _busy ? null : () => _pick(ImageSource.gallery),
              child: Text(l10n.choosePhoto),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          onPressed: _busy || photo == null ? null : () => _upload(photo),
          child: Text(l10n.uploadPhoto),
        ),
      ],
    );
  }
}
