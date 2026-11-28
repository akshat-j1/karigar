import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as image;

import '../contracts/photo_quality.dart';
import '../contracts/prepared_photo.dart';

const maxProductPhotoBytes = 512 * 1024;

Future<PreparedPhoto> prepareProductPhoto(Uint8List bytes) =>
    compute(analyzeProductPhoto, bytes);

PreparedPhoto analyzeProductPhoto(Uint8List bytes) {
  if (bytes.isEmpty || bytes.length > 16 * 1024 * 1024) {
    throw const FormatException('Unsupported photo size');
  }
  final decoder = image.findDecoderForData(bytes);
  if (decoder is! image.JpegDecoder &&
      decoder is! image.PngDecoder &&
      decoder is! image.WebPDecoder) {
    throw const FormatException('Choose a JPEG, PNG or WebP photo');
  }
  final info = decoder!.startDecode(bytes);
  if (info == null || info.width * info.height > 16000000) {
    throw const FormatException('Unsupported photo dimensions');
  }
  var photo = image.bakeOrientation(decoder.decodeFrame(0)!);
  photo.exif = image.ExifData();
  final metricScale = math.min(1.0, 220 / math.max(photo.width, photo.height));
  final metric = image.copyResize(
    photo,
    width: math.max(1, (photo.width * metricScale).round()),
    height: math.max(1, (photo.height * metricScale).round()),
    interpolation: image.Interpolation.linear,
  );
  final pixels = Float64List(metric.width * metric.height);
  var sum = 0.0;
  var squares = 0.0;
  for (final pixel in metric) {
    final gray =
        pixel.rNormalized * 76.245 +
        pixel.gNormalized * 149.685 +
        pixel.bNormalized * 29.07;
    pixels[pixel.y * metric.width + pixel.x] = gray;
    sum += gray;
    squares += gray * gray;
  }
  final average = sum / pixels.length;
  var laplacianSquares = 0.0;
  var interior = 0;
  for (var y = 1; y < metric.height - 1; y++) {
    for (var x = 1; x < metric.width - 1; x++) {
      final i = y * metric.width + x;
      final laplacian =
          4 * pixels[i] -
          pixels[i - 1] -
          pixels[i + 1] -
          pixels[i - metric.width] -
          pixels[i + metric.width];
      laplacianSquares += laplacian * laplacian;
      interior++;
    }
  }
  final report = PhotoQualityReport.evaluate(
    width: photo.width,
    height: photo.height,
    brightness: average,
    contrast: math.sqrt(
      math.max(0, squares / pixels.length - average * average),
    ),
    sharpness: interior == 0 ? 0 : laplacianSquares / interior,
  );
  final ratio = photo.width / photo.height;
  for (final maxSide in [1600, 1200, 900, 700, 480, 320]) {
    if (math.max(photo.width, photo.height) > maxSide) {
      photo = photo.width >= photo.height
          ? image.copyResize(photo, width: maxSide)
          : image.copyResize(photo, height: maxSide);
    }
    for (final quality in [86, 70, 52]) {
      final compressed = image.encodeJpg(
        photo,
        quality: quality,
        chroma: image.JpegChroma.yuv420,
      );
      if (compressed.length <= maxProductPhotoBytes) {
        return PreparedPhoto(compressed, report, ratio);
      }
    }
  }
  throw const FormatException('Photo exceeds upload budget');
}
