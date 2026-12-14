import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Displays the active app logo:
/// - `''` or `'asset:assets/images/om_logo.jpg'` -> Default MAVTAR Mandala logo
/// - `'asset:assets/images/om_logo_classic.jpg'` -> Classic OM Emblem logo
/// - Any local file path -> Custom uploaded logo with safe fallback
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

  static const String defaultAssetPath = 'assets/images/om_logo_classic.jpg';
  static const String whiteMavtarAssetPath = 'assets/images/om_logo.jpg';
  static const String whiteMavtarKey = 'asset:$whiteMavtarAssetPath';
  static const String classicAssetPath = 'assets/images/om_logo_classic.jpg';
  static const String classicKey = 'asset:$classicAssetPath';
  static const MethodChannel _iconChannel = MethodChannel('emb_cal/app_icon');

  /// Updates the native macOS Dock & .app bundle icon when the user switches logos.
  static Future<void> applyNativeDesktopIcon(String logoPath) async {
    if (kIsWeb || !Platform.isMacOS || Platform.environment.containsKey('FLUTTER_TEST')) {
      return;
    }
    try {
      await _iconChannel.invokeMethod('setAppIcon', {'path': logoPath});
    } catch (_) {
      // Ignore if running on an unsupported runner or test environment
    }
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = logoPath.trim();
    if (trimmed.startsWith('asset:')) {
      final assetPath = trimmed.substring('asset:'.length);
      return Image.asset(
        assetPath,
        width: width,
        height: height,
        fit: fit,
        filterQuality: FilterQuality.high,
        errorBuilder: (context, error, stackTrace) => _defaultAsset(),
      );
    }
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
