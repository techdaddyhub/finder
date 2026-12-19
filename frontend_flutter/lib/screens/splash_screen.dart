import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/motion/finder_motion.dart';
import '../core/theme/finder_colors.dart';
import '../core/widgets/finder_brand_logo.dart';
import '../providers/finder_providers.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1150), () {
      if (mounted) {
        context.go('/home');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = ref.watch(settingsProvider).reducedMotion;
    final colors = context.finderColors;

    return Scaffold(
      backgroundColor: colors.dossierCanvas,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadarPulseRing(
              size: 132,
              animate: !reducedMotion,
              child: const FinderBrandLogo(
                size: 86,
                borderRadius: 24,
                glow: true,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Finder',
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    letterSpacing: -0.8,
                  ),
            )
                .animate()
                .fadeIn(duration: reducedMotion ? 1.ms : 350.ms)
                .slideY(begin: reducedMotion ? 0 : 0.2, end: 0),
            const SizedBox(height: 6),
            Text(
              'Verified B2B Lead Intelligence & Public Profile Radar',
              style: Theme.of(context).textTheme.bodySmall,
            )
                .animate()
                .fadeIn(delay: reducedMotion ? 0.ms : 150.ms, duration: 350.ms),
          ],
        ),
      ),
    );
  }
}
