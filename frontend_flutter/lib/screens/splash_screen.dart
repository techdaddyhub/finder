import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/motion/finder_motion.dart';
import '../core/theme/finder_colors.dart';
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
              size: 110,
              animate: !reducedMotion,
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      FinderColors.darkHighlight,
                      FinderColors.darkAccent,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: FinderColors.darkAccent.withValues(alpha: 0.42),
                      blurRadius: 26,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.radar_rounded,
                  color: Colors.white,
                  size: 34,
                ),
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
