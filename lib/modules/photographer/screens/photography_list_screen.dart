import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../services/user_profile_service.dart';
import '../models/photography_model.dart';
import '../services/photography_service.dart';
import '../widgets/photography_package_card.dart';
import 'photography_details_screen.dart';
import 'photography_posts_screen.dart';
import 'user/booking_history_screen.dart';
import 'vendor/add_photography_screen.dart';
import 'vendor/add_post_screen.dart';
import 'vendor/vendor_requests_screen.dart';

class PhotographyListScreen extends StatefulWidget {
  const PhotographyListScreen({super.key});

  @override
  State<PhotographyListScreen> createState() => _PhotographyListScreenState();
}

class _PhotographyListScreenState extends State<PhotographyListScreen> {
  final PhotographyService service = PhotographyService();
  final UserProfileService _profileService = UserProfileService();
  late Future<List<PhotographyModel>> packagesFuture;
  String role = 'user';

  @override
  void initState() {
    super.initState();
    packagesFuture = service.fetchPhotographyPackages();
    _getRole();
  }

  Future<void> _getRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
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
    });
  }

  Future<void> _refresh() async {
    setState(() {
      packagesFuture = service.fetchPhotographyPackages();
    });
    await packagesFuture;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Photography'),
        actions: [
          IconButton(
            icon: const Icon(Icons.collections_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PhotographyPostsScreen(),
                ),
              );
            },
          ),
          if (role == 'photography')
            IconButton(
              icon: const Icon(Icons.add_a_photo_outlined),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddPhotographyScreen()),
                );
                await _refresh();
              },
            ),
          if (role == 'photography')
            IconButton(
              icon: const Icon(Icons.add_photo_alternate_outlined),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddPostScreen()),
                );
              },
            ),
          if (role == 'photography')
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const VendorRequestsScreen(),
                  ),
                );
              },
            ),
          if (role == 'user')
            IconButton(
              icon: const Icon(Icons.book_outlined),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const BookingHistoryScreen(),
                  ),
                );
              },
            ),
        ],
      ),
      body: FutureBuilder<List<PhotographyModel>>(
        future: packagesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Failed to load: ${snapshot.error}'));
          }

          final packages = snapshot.data ?? [];
          if (packages.isEmpty) {
            return const Center(child: Text('No photography packages found'));
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: packages.length,
              itemBuilder: (context, index) {
                final package = packages[index];
                return PhotographyPackageCard(
                  package: package,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PhotographyDetailsScreen(package: package),
                      ),
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}
