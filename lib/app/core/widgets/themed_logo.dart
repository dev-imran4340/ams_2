import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

/// Renders a transparent-background brand logo with a dynamic gradient mask
/// driven by the active 4-color theme (`AppColors.primary` -> `AppColors.secondary`).
class ThemedLogo extends StatelessWidget {
  final String assetPath;
  final double? height;
  final double? width;
  final BoxFit fit;

  const ThemedLogo({
    super.key,
    required this.assetPath,
    this.height,
    this.width,
    this.fit = BoxFit.contain,
  });

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (Rect bounds) => LinearGradient(
        colors: [AppColors.primary, AppColors.secondary],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(bounds),
      child: Image.asset(
        assetPath,
        height: height,
        width: width,
        fit: fit,
      ),
    );
  }
}
