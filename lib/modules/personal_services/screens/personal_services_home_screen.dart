import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../services/user_profile_service.dart';
import 'dj_home_screen.dart';
import 'makeup_home_screen.dart';
import 'mehendi_home_screen.dart';

class PersonalServicesHomeScreen extends StatefulWidget {
  const PersonalServicesHomeScreen({super.key});

  @override
  State<PersonalServicesHomeScreen> createState() =>
      _PersonalServicesHomeScreenState();
}

class _PersonalServicesHomeScreenState extends State<PersonalServicesHomeScreen> {
  final UserProfileService _profileService = UserProfileService();
  String role = 'user';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        setState(() => isLoading = false);
        return;
      }

      final fetchedRole = await _profileService.resolveRole(
        user,
        defaultRole: 'user',
        createIfMissing: true,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        role = fetchedRole;
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() => isLoading = false);
    }
  }

  void _openModule(Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  bool get _isMehendiVendor => role == 'mehendi';
  bool get _isMakeupVendor => role == 'makeup';
  bool get _isDjVendor => role == 'dj';

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4FBFA),
      appBar: AppBar(
        title: const Text('Personal Services'),
        backgroundColor: const Color(0xFF0E5F5C),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _serviceCard(
            title: 'Makeup Artist',
            subtitle: _isMakeupVendor
                ? 'Open your vendor module'
                : 'Browse makeup artists and packages',
            icon: Icons.face_retouching_natural,
            color: Colors.pink,
            onTap: () => _openModule(
              MakeupHomeScreen(isVendor: _isMakeupVendor),
            ),
          ),
          const SizedBox(height: 14),
          _serviceCard(
            title: 'Mehendi Artist',
            subtitle: _isMehendiVendor
                ? 'Open your vendor module'
                : 'Browse mehendi designs and packages',
            icon: Icons.brush,
            color: Colors.brown,
            onTap: () => _openModule(
              MehendiHomeScreen(isVendor: _isMehendiVendor),
            ),
          ),
          const SizedBox(height: 14),
          _serviceCard(
            title: 'DJ Band',
            subtitle: _isDjVendor
                ? 'Open your vendor module'
                : 'Browse DJ brands and bookings',
            icon: Icons.music_note,
            color: Colors.deepPurple,
            onTap: () => _openModule(
              DjHomeScreen(isVendor: _isDjVendor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _serviceCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.35)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: color.withOpacity(0.15),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.black54),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16, color: color),
          ],
        ),
      ),
    );
  }
}
