import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../services/user_profile_service.dart';
import 'photography_list_screen.dart';
import 'user/booking_history_screen.dart';
import 'vendor/vendor_requests_screen.dart';

class PhotographyHomeScreen extends StatefulWidget {
  const PhotographyHomeScreen({super.key});

  @override
  State<PhotographyHomeScreen> createState() => _PhotographyHomeScreenState();
}

class _PhotographyHomeScreenState extends State<PhotographyHomeScreen> {
  final UserProfileService _profileService = UserProfileService();
  String role = 'user';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _getRole();
  }

  Future<void> _getRole() async {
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
      role = _profileService.normalizeRoleValue(fetchedRole);
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final secondaryTab = role == 'photography'
        ? const VendorRequestsScreen()
        : const BookingHistoryScreen();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Photography Module'),
          bottom: TabBar(
            tabs: [
              const Tab(text: 'Packages'),
              Tab(text: role == 'photography' ? 'Requests' : 'Bookings'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            const PhotographyListScreen(),
            secondaryTab,
          ],
        ),
      ),
    );
  }
}
