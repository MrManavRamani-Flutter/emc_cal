import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

/// Displays the user's custom app logo if configured and readable on disk,
/// otherwise falls back to the built-in MAVTAR Embroidery Works logo asset.
class AppLogoImage extends StatelessWidget {
  final String logoPath;
  final double? width;
  final double? height;
  final BoxFit fit;

  const AppLogoImage({
    super.key,
    required this.logoPath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  static const String defaultAssetPath = 'assets/images/om_logo.jpg';

  @override
  Widget build(BuildContext context) {
    final trimmed = logoPath.trim();
    if (!kIsWeb && trimmed.isNotEmpty) {
      final file = File(trimmed);
      if (file.existsSync()) {
        return Image.file(
          file,
          width: width,
          height: height,
          fit: fit,
          filterQuality: FilterQuality.high,
          errorBuilder: (context, error, stackTrace) => _defaultAsset(),
        );
      }
    }
    return _defaultAsset();
  }

  Widget _defaultAsset() {
    return Image.asset(
      defaultAssetPath,
      width: width,
      height: height,
      fit: fit,
      filterQuality: FilterQuality.high,
    );
  }
}
