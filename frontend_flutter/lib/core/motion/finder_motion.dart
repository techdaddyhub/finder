import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/finder_colors.dart';

/// Tactile press wrapper with subtle 0.97 scale-down & soft emerald ripple.
class TactilePress extends StatefulWidget {
  const TactilePress({
    super.key,
    required this.child,
    required this.onTap,
    this.borderRadius = 14,
    this.reducedMotion = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double borderRadius;
  final bool reducedMotion;

  @override
  State<TactilePress> createState() => _TactilePressState();
}

class _TactilePressState extends State<TactilePress> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scale = (_pressed && !widget.reducedMotion) ? 0.97 : 1.0;
    return GestureDetector(
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null ? null : (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            splashColor: FinderColors.darkHighlight.withValues(alpha: 0.16),
            highlightColor: FinderColors.darkAccent.withValues(alpha: 0.08),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// WhatsApp-style crisp emerald double-check mark (✓✓) pop-in for MX-verified emails.
class EmeraldDoubleCheck extends StatelessWidget {
  const EmeraldDoubleCheck({
    super.key,
    required this.verified,
    this.size = 16,
    this.reducedMotion = false,
  });

  final bool verified;
  final double size;
  final bool reducedMotion;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      verified ? Icons.done_all_rounded : Icons.done_rounded,
      size: size,
      color: verified
          ? FinderColors.darkHighlight
          : context.finderColors.textSecondary,
    );
    if (!verified || reducedMotion) return icon;
    return icon
        .animate()
        .scale(
          begin: const Offset(0.5, 0.5),
          end: const Offset(1.0, 1.0),
          duration: 280.ms,
          curve: Curves.elasticOut,
        )
        .fadeIn(duration: 180.ms);
  }
}

/// Copy button that morphs briefly into a green checkmark + "Copied" pill.
class CopyMorphButton extends StatefulWidget {
  const CopyMorphButton({
    super.key,
    required this.value,
    this.label,
    this.compact = false,
  });

  final String value;
  final String? label;
  final bool compact;

  @override
  State<CopyMorphButton> createState() => _CopyMorphButtonState();
}

class _CopyMorphButtonState extends State<CopyMorphButton> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.value));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.finderColors;
    return TactilePress(
      borderRadius: 10,
      onTap: _copy,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 8 : 10,
          vertical: widget.compact ? 5 : 6,
        ),
        decoration: BoxDecoration(
          color: _copied
              ? FinderColors.darkHighlight.withValues(alpha: 0.18)
              : colors.inputFill,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: _copied ? FinderColors.darkHighlight : colors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _copied ? Icons.check_rounded : Icons.copy_rounded,
              size: 14,
              color: _copied ? FinderColors.darkHighlight : colors.textSecondary,
            ),
            if (!widget.compact || _copied || widget.label != null) ...[
              const SizedBox(width: 5),
              Text(
                _copied ? 'Copied' : (widget.label ?? 'Copy'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _copied ? FinderColors.darkHighlight : colors.textPrimary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Concentric #25D366 radar pulse ring for Splash logo and incoming World Map leads.
class RadarPulseRing extends StatelessWidget {
  const RadarPulseRing({
    super.key,
    required this.child,
    this.size = 52,
    this.color = FinderColors.darkHighlight,
    this.animate = true,
  });

  final Widget child;
  final double size;
  final Color color;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (animate)
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color.withValues(alpha: 0.65), width: 2),
                color: color.withValues(alpha: 0.14),
              ),
            )
                .animate(onPlay: (c) => c.repeat())
                .scale(
                  begin: const Offset(0.55, 0.55),
                  end: const Offset(1.35, 1.35),
                  duration: 1600.ms,
                  curve: Curves.easeOutCubic,
                )
                .fadeOut(duration: 1600.ms),
          child,
        ],
      ),
    );
  }
}

/// Dark-emerald-tinted shimmer skeleton while leads are actively crawling.
class ShimmerLeadRow extends StatelessWidget {
  const ShimmerLeadRow({super.key, this.reducedMotion = false});

  final bool reducedMotion;

  @override
  Widget build(BuildContext context) {
    final colors = context.finderColors;
    final card = Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: colors.inputFill,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 13,
                  width: 150,
                  decoration: BoxDecoration(
                    color: colors.inputFill,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 11,
                  width: 220,
                  decoration: BoxDecoration(
                    color: colors.inputFill,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      height: 18,
                      width: 78,
                      decoration: BoxDecoration(
                        color: colors.inputFill,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      height: 18,
                      width: 64,
                      decoration: BoxDecoration(
                        color: colors.inputFill,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (reducedMotion) return card;
    return card.animate(onPlay: (c) => c.repeat()).shimmer(
          duration: 1250.ms,
          color: FinderColors.darkAccent.withValues(alpha: 0.22),
        );
  }
}

/// Subtle WhatsApp-inspired geometric dot/motif pattern for the Lead Dossier Drawer canvas.
class DossierPatternBackground extends StatelessWidget {
  const DossierPatternBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Container(
      color: context.finderColors.dossierCanvas,
      child: CustomPaint(
        painter: _SubtlePatternPainter(
          dotColor: (isDark ? FinderColors.darkAccent : FinderColors.lightAccent)
              .withValues(alpha: isDark ? 0.06 : 0.07),
        ),
        child: child,
      ),
    );
  }
}

class _SubtlePatternPainter extends CustomPainter {
  const _SubtlePatternPainter({required this.dotColor});
  final Color dotColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = dotColor;
    const step = 28.0;
    for (double y = 14; y < size.height; y += step) {
      for (double x = 14; x < size.width; x += step) {
        final offsetX = ((y ~/ step).isOdd) ? step * 0.5 : 0.0;
        canvas.drawCircle(Offset(x + offsetX, y), 1.4, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SubtlePatternPainter oldDelegate) =>
      oldDelegate.dotColor != dotColor;
}
