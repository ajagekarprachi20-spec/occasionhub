import 'package:carousel_slider/carousel_slider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../core/app_controller.dart';
import '../core/app_theme.dart';
import '../modules/decoration/screens/decoration_home_screen.dart';
import '../modules/hall/screens/hall_home_screen.dart';
import '../modules/personal_services/screens/personal_services_home_screen.dart';
import '../modules/photographer/screens/photography_home_screen.dart';
import '../services/auth_service.dart';
import '../services/user_profile_service.dart';
import '../widgets/occasionhub_logo.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _profileService = UserProfileService();

  Map<String, dynamic>? profile;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final firebaseUser = FirebaseAuth.instance.currentUser;

      if (firebaseUser == null) {
        if (mounted) {
          setState(() => isLoading = false);
        }
        return;
      }

      final data = await _profileService.resolveProfile(
        firebaseUser,
        createIfMissing: true,
      );

      profile = data ??
          {
            'id': firebaseUser.uid,
            'email': firebaseUser.email,
            'role': 'user',
            'name': firebaseUser.displayName ?? 'User',
          };
    } catch (_) {
      profile = {
        'role': 'user',
        'email': FirebaseAuth.instance.currentUser?.email ?? 'unknown',
        'name': FirebaseAuth.instance.currentUser?.displayName ?? 'User',
      };
    }

    if (mounted) {
      setState(() => isLoading = false);
    }
  }

  Future<void> _openProfile() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );

    if (updated == true) {
      await _loadProfile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully')),
        );
      }
    }
  }

  Future<void> _logout() async {
    await AuthService().signOut();
    if (!mounted) {
      return;
    }

    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final role = profile?['role']?.toString() ?? 'user';
    final theme = Theme.of(context);
    final isDarkMode = AppControllerScope.of(context).isDarkMode;
    final modules = <_HomeModule>[
      _HomeModule(
        title: 'Hall Booking',
        image: 'assets/images/hall.jpeg',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const HallHomeScreen()),
          );
        },
      ),
      _HomeModule(
        title: 'Catering',
        image: 'assets/images/catering.jpeg',
        onTap: () => Navigator.pushNamed(context, '/catering'),
      ),
      _HomeModule(
        title: 'Decoration',
        image: 'assets/images/decoration.jpeg',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DecorationHomeScreen(role: role),
            ),
          );
        },
      ),
      _HomeModule(
        title: 'Services',
        image: 'assets/images/services.jpeg',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const PersonalServicesHomeScreen(),
            ),
          );
        },
      ),
      _HomeModule(
        title: 'Photography',
        image: 'assets/images/photography.jpeg',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PhotographyHomeScreen()),
          );
        },
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.brandPrimary,
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: const Row(
          children: [
            Icon(
              Icons.celebration_rounded,
              color: AppTheme.brandHighlight,
              size: 24,
            ),
            SizedBox(width: 10),
            Text(
              'OccasionHub',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(28),
                    bottomRight: Radius.circular(28),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const OccasionHubLogo(compact: true),
                    const SizedBox(height: 16),
                    Text(
                      (profile?['name'] ?? 'User').toString(),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (profile?['email'] ?? '').toString(),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withOpacity(0.85),
                      ),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Edit Profile'),
                onTap: () {
                  Navigator.pop(context);
                  Future.microtask(_openProfile);
                },
              ),
              SwitchListTile(
                secondary: Icon(
                  isDarkMode ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                ),
                title: Text(isDarkMode ? 'Dark Mode' : 'Light Mode'),
                value: isDarkMode,
                onChanged: (value) {
                  AppControllerScope.of(context).toggleDarkMode(value);
                },
              ),
              ListTile(
                leading: const Icon(Icons.payment_outlined),
                title: const Text('Payments & Bills'),
                onTap: () {
                  Navigator.pop(context);
                  Future.microtask(() {
                    Navigator.pushNamed(context, '/payment');
                  });
                },
              ),
              const Spacer(),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.redAccent),
                title: const Text('Logout'),
                onTap: () {
                  Navigator.pop(context);
                  Future.microtask(_logout);
                },
              ),
            ],
          ),
        ),
      ),
      body: Container(
        color: isDarkMode ? AppTheme.darkCanvas : const Color(0xFFF1F6F7),
        child: RefreshIndicator(
          onRefresh: _loadProfile,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 20),
            children: [
              _HomeHeroCarousel(
                images: const [
                  'assets/images/decoration.jpeg',
                  'assets/images/hall.jpeg',
                  'assets/images/catering_banner.jpeg',
                  'assets/images/photography.jpeg',
                ],
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DecorationHomeScreen(role: role),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              _HomeBannerCard(module: modules[0]),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _HomeGridCard(module: modules[1])),
                  const SizedBox(width: 10),
                  Expanded(child: _HomeGridCard(module: modules[2])),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _HomeGridCard(module: modules[3])),
                  const SizedBox(width: 10),
                  Expanded(child: _HomeGridCard(module: modules[4])),
                ],
              ),
              const SizedBox(height: 16),
              _BookingPaymentButton(
                onTap: () => Navigator.pushNamed(context, '/payment'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeModule {
  const _HomeModule({
    required this.title,
    required this.image,
    required this.onTap,
  });

  final String title;
  final String image;
  final VoidCallback onTap;
}

class _HomeHeroCarousel extends StatelessWidget {
  const _HomeHeroCarousel({
    required this.images,
    required this.onTap,
  });

  final List<String> images;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: CarouselSlider(
        items: images
            .map(
              (image) => _ImageTile(
                image: image,
                onTap: onTap,
                borderRadius: 22,
                height: 146,
                overlay: LinearGradient(
                  colors: [
                    Colors.white.withOpacity(0.08),
                    Colors.black.withOpacity(0.12),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            )
            .toList(),
        options: CarouselOptions(
          height: 146,
          viewportFraction: 1,
          autoPlay: true,
          autoPlayInterval: const Duration(seconds: 3),
          autoPlayAnimationDuration: const Duration(milliseconds: 750),
          enlargeCenterPage: false,
        ),
      ),
    );
  }
}

class _HomeBannerCard extends StatelessWidget {
  const _HomeBannerCard({required this.module});

  final _HomeModule module;

  @override
  Widget build(BuildContext context) {
    return _ImageTile(
      image: module.image,
      onTap: module.onTap,
      borderRadius: 22,
      height: 170,
      child: _ModuleTitleOverlay(
        title: module.title,
        borderRadius: 22,
      ),
    );
  }
}

class _HomeGridCard extends StatelessWidget {
  const _HomeGridCard({required this.module});

  final _HomeModule module;

  @override
  Widget build(BuildContext context) {
    return _ImageTile(
      image: module.image,
      onTap: module.onTap,
      borderRadius: 20,
      height: 164,
      child: _ModuleTitleOverlay(
        title: module.title,
        borderRadius: 20,
      ),
    );
  }
}

class _ModuleTitleOverlay extends StatelessWidget {
  const _ModuleTitleOverlay({
    required this.title,
    required this.borderRadius,
  });

  final String title;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            Colors.black.withOpacity(0.72),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      padding: const EdgeInsets.all(16),
      alignment: Alignment.bottomLeft,
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          shadows: [
            Shadow(
              color: Colors.black54,
              blurRadius: 8,
            ),
          ],
        ),
      ),
    );
  }
}

class _ImageTile extends StatelessWidget {
  const _ImageTile({
    required this.image,
    required this.onTap,
    required this.borderRadius,
    required this.height,
    this.overlay,
    this.child,
  });

  final String image;
  final VoidCallback onTap;
  final double borderRadius;
  final double height;
  final Gradient? overlay;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(borderRadius),
        onTap: onTap,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(borderRadius),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  image,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) {
                    return Container(
                      color: AppTheme.lightSurfaceTint,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.image_not_supported_outlined,
                        size: 36,
                        color: AppTheme.brandPrimary,
                      ),
                    );
                  },
                ),
                if (overlay != null)
                  DecoratedBox(
                    decoration: BoxDecoration(gradient: overlay),
                  ),
                if (child != null) child!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BookingPaymentButton extends StatelessWidget {
  const _BookingPaymentButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: ElevatedButton.icon(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.brandPrimary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        icon: const Icon(Icons.credit_card_outlined),
        label: const Text(
          'Booking & Payment',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
