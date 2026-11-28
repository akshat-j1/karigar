import 'dart:typed_data';

import 'photo_quality.dart';

class PreparedPhoto {
  const PreparedPhoto(this.jpeg, this.report, this.aspectRatio);
  final Uint8List jpeg;
  final PhotoQualityReport report;
  final double aspectRatio;
}
