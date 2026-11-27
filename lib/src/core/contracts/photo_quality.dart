/// Guidance issues detected by client-side product photography checks.
enum PhotoIssue { tooDark, tooBright, blurry, tooSmall, flat }

/// Forgiving thresholds derived from workshop/courtyard seller testing.
abstract final class PhotoQualityThresholds {
  static const int minWidth = 700;
  static const double minBrightness = 55;
  static const double maxBrightness = 215;
  static const double minSharpness = 90;
  static const double minContrast = 18;
}

/// Platform-agnostic report for native Android camera/photo guidance.
class PhotoQualityReport {
  const PhotoQualityReport({
    required this.width,
    required this.height,
    required this.brightness,
    required this.contrast,
    required this.sharpness,
    required this.issues,
    required this.score,
  });

  final int width;
  final int height;
  final double brightness;
  final double contrast;
  final double sharpness;
  final List<PhotoIssue> issues;
  final int score;

  bool get isAcceptable => issues.isEmpty;

  /// Evaluates raw image metrics against [PhotoQualityThresholds].
  factory PhotoQualityReport.evaluate({
    required int width,
    required int height,
    required double brightness,
    required double contrast,
    required double sharpness,
  }) {
    final issues = <PhotoIssue>[];
    if (width < PhotoQualityThresholds.minWidth) {
      issues.add(PhotoIssue.tooSmall);
    }
    if (brightness < PhotoQualityThresholds.minBrightness) {
      issues.add(PhotoIssue.tooDark);
    } else if (brightness > PhotoQualityThresholds.maxBrightness) {
      issues.add(PhotoIssue.tooBright);
    }
    if (contrast < PhotoQualityThresholds.minContrast) {
      issues.add(PhotoIssue.flat);
    }
    if (sharpness < PhotoQualityThresholds.minSharpness) {
      issues.add(PhotoIssue.blurry);
    }
    final penalty = issues.length * 18;
    final score = (100 - penalty).clamp(0, 100);
    return PhotoQualityReport(
      width: width,
      height: height,
      brightness: brightness,
      contrast: contrast,
      sharpness: sharpness,
      issues: List.unmodifiable(issues),
      score: score,
    );
  }
}
