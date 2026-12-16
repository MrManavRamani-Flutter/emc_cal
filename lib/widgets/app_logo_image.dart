import 'package:flutter/material.dart';

/// Displays the fixed Classic OM app logo across the sidebar header and splash screen.
class AppLogoImage extends StatelessWidget {
  final String logoPath;
  final double? width;
  final double? height;
  final BoxFit fit;

  const AppLogoImage({
    super.key,
    this.logoPath = '',
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  static const String defaultAssetPath = 'assets/images/om_logo_classic.jpg';
  static const String classicAssetPath = 'assets/images/om_logo_classic.jpg';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      defaultAssetPath,
      width: width,
      height: height,
      fit: fit,
      filterQuality: FilterQuality.high,
    );
  }
}
