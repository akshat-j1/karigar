import 'dart:typed_data';

import '../contracts/contracts.dart';

abstract interface class ProductPhotoRepository {
  Future<void> upload(Product product, Uint8List bytes, double aspectRatio);
}
