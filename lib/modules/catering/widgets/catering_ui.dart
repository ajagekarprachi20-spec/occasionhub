import 'package:flutter/material.dart';

class CateringPalette {
  static const canvas = Color(0xFFFFF7F0);
  static const surface = Color(0xFFFFFCF8);
  static const ink = Color(0xFF2B211B);
  static const muted = Color(0xFF7E6557);
  static const ember = Color(0xFFEB7C4D);
  static const saffron = Color(0xFFFFC66D);
  static const herb = Color(0xFF3F7A58);
  static const cocoa = Color(0xFF8A4D37);
  static const stroke = Color(0xFFF1D5C0);
}

class CateringBackground extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const CateringBackground({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 0),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFFFFF6ED),
            Color(0xFFFFEBDD),
            Color(0xFFFFF9F2),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -50,
            right: -20,
            child: _GlowOrb(
              size: 170,
              color: CateringPalette.saffron.withOpacity(0.35),
            ),
          ),
          Positioned(
            left: -40,
            bottom: 100,
            child: _GlowOrb(
              size: 140,
              color: CateringPalette.ember.withOpacity(0.18),
            ),
          ),
          Padding(
            padding: padding,
            child: child,
          ),
        ],
      ),
    );
  }
}

class CateringSurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  const CateringSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: CateringPalette.surface.withOpacity(0.96),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: CateringPalette.stroke),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: child,
    );
  }
}

class CateringBadge extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  const CateringBadge({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: foreground),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class CateringEmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const CateringEmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CateringSurfaceCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: CateringPalette.saffron.withOpacity(0.3),
              child: Icon(icon, color: CateringPalette.cocoa, size: 28),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: CateringPalette.ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: CateringPalette.muted,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

AppBar buildCateringAppBar({
  required String title,
  List<Widget>? actions,
}) {
  return AppBar(
    backgroundColor: CateringPalette.canvas,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    title: Text(
      title,
      style: const TextStyle(
        color: CateringPalette.ink,
        fontWeight: FontWeight.w800,
      ),
    ),
    iconTheme: const IconThemeData(color: CateringPalette.ink),
    actions: actions,
  );
}

class _GlowOrb extends StatelessWidget {
  final double size;
  final Color color;

  const _GlowOrb({
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          boxShadow: [
            BoxShadow(
              color: color,
              blurRadius: 80,
              spreadRadius: 10,
            ),
          ],
        ),
      ),
    );
  }
}
