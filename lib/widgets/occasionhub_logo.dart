import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class OccasionHubLogo extends StatelessWidget {
  const OccasionHubLogo({
    super.key,
    this.showSubtitle = false,
    this.compact = false,
  });

  final bool showSubtitle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final titleSize = compact ? 20.0 : 30.0;
    final subtitleColor =
        Theme.of(context).colorScheme.onSurface.withOpacity(0.7);
    final badgeSize = compact ? 42.0 : 56.0;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: badgeSize,
          height: badgeSize,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.brandPrimary, AppTheme.brandAccent],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(compact ? 14 : 18),
            boxShadow: [
              BoxShadow(
                color: AppTheme.brandPrimary.withOpacity(0.22),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: 9,
                right: 9,
                child: Container(
                  width: compact ? 9 : 12,
                  height: compact ? 9 : 12,
                  decoration: const BoxDecoration(
                    color: AppTheme.brandHighlight,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Text(
                'OH',
                style: textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                ),
              ),
              Positioned(
                bottom: 8,
                child: Container(
                  width: compact ? 24 : 30,
                  height: 3,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.88),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'OccasionHub',
              style: textTheme.titleLarge?.copyWith(
                fontSize: titleSize,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            if (showSubtitle)
              Text(
                'Plan it. Book it. Celebrate it.',
                style: textTheme.bodySmall?.copyWith(
                  color: subtitleColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
