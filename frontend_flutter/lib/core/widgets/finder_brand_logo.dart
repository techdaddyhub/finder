import 'package:flutter/material.dart';
import '../theme/finder_colors.dart';

/// Displays Finder's 3D "F" + Google Map logo asset with rounded glass framing and subtle glow.
class FinderBrandLogo extends StatelessWidget {
  const FinderBrandLogo({
    super.key,
    this.size = 40,
    this.borderRadius = 11,
    this.glow = false,
  });

  final double size;
  final double borderRadius;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: const Color(0xFF4285F4).withValues(alpha: 0.42),
          width: 1.2,
        ),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: const Color(0xFF4285F4).withValues(alpha: 0.34),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
                BoxShadow(
                  color: FinderColors.darkHighlight.withValues(alpha: 0.24),
                  blurRadius: 16,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 1),
        child: Image.asset(
          'assets/images/finder_logo_3d.png',
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
          errorBuilder: (_, _, _) => Container(
            color: FinderColors.darkSurface,
            child: const Icon(
              Icons.radar_rounded,
              color: FinderColors.darkHighlight,
            ),
          ),
        ),
      ),
    );
  }
}
