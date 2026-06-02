import 'package:flutter/material.dart';

import 'catering_add_menu_screen.dart';
import 'catering_add_package_screen.dart';
import 'catering_add_post.dart';
import 'catering_bookings_screen.dart';
import 'catering_menu_screen.dart';
import 'catering_package_details_screen.dart';
import 'catering_posts_screen.dart';
import 'catering_reviews_screen.dart';
import 'catering_service_v2.dart';

class CateringPackagesScreen extends StatefulWidget {
  final bool embedded;

  const CateringPackagesScreen({
    super.key,
    this.embedded = false,
  });

  @override
  State<CateringPackagesScreen> createState() => _CateringPackagesScreenState();
}

class _CateringPackagesScreenState extends State<CateringPackagesScreen> {
  final CateringServiceV2 service = CateringServiceV2();
  String role = 'user';
  late Future<List<Map<String, dynamic>>> packagesFuture;

  @override
  void initState() {
    super.initState();
    packagesFuture = service.fetchPackages();
    _loadRole();
  }

  Future<void> _loadRole() async {
    String fetchedRole = 'user';
    try {
      fetchedRole = await service.fetchRole();
    } catch (_) {}
    if (!mounted) {
      return;
    }
    setState(() => role = fetchedRole);
  }

  Future<void> _refresh() async {
    setState(() {
      packagesFuture = service.fetchPackages();
    });
    await packagesFuture;
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = service.user?.uid;
    final isVendor = role == 'catering';
    final packageList = FutureBuilder<List<Map<String, dynamic>>>(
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
          return const Center(child: Text('No catering packages found'));
        }

        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: packages.length,
            itemBuilder: (context, index) {
              final package = packages[index];
              final imageUrl = (package['image_url'] ?? '').toString();
              final isOwnedByVendor = isVendor && package['vendor_id'] == currentUserId;

              return Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 4,
                margin: const EdgeInsets.only(bottom: 16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CateringPackageDetailsScreen(package: package),
                      ),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                            child: imageUrl.isEmpty
                                ? Container(
                                    height: 180,
                                    width: double.infinity,
                                    color: Colors.grey.shade200,
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.restaurant_menu_outlined,
                                      size: 42,
                                    ),
                                  )
                                : Image.network(
                                    imageUrl,
                                    height: 180,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      height: 180,
                                      color: Colors.grey.shade200,
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.broken_image_outlined,
                                        size: 42,
                                      ),
                                    ),
                                  ),
                          ),
                          if (isOwnedByVendor)
                            Positioned(
                              right: 8,
                              top: 8,
                              child: CircleAvatar(
                                backgroundColor: Colors.black54,
                                child: IconButton(
                                  onPressed: () async {
                                    await service.deletePackage(package['id'].toString());
                                    await _refresh();
                                  },
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (package['package_name'] ?? 'Package').toString(),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${(package['event_type'] ?? 'Event').toString()} | ${(package['food_type'] ?? 'Menu').toString()} | ${(package['people_count'] ?? '-').toString()} guests',
                              style: TextStyle(color: Colors.grey.shade700),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Rs. ${(package['price'] ?? 0).toString()}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Colors.teal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );

    if (widget.embedded) {
      return packageList;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catering'),
        actions: [
          IconButton(
            icon: const Icon(Icons.restaurant_menu_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CateringMenuScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.collections_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CateringPostsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.rate_review_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CateringReviewsScreen()),
              );
            },
          ),
          if (isVendor)
            IconButton(
              icon: const Icon(Icons.add_box_outlined),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CateringAddPackageScreen(),
                  ),
                );
                await _refresh();
              },
            ),
          if (isVendor)
            PopupMenuButton<String>(
              onSelected: (value) async {
                if (value == 'menu') {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CateringAddMenuScreen(),
                    ),
                  );
                  return;
                }

                if (value == 'post') {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CateringAddPost(),
                    ),
                  );
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'menu', child: Text('Add Menu Item')),
                PopupMenuItem(value: 'post', child: Text('Add Gallery Post')),
              ],
            ),
          IconButton(
            icon: Icon(
              isVendor ? Icons.notifications_outlined : Icons.book_outlined,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CateringBookingsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: packageList,
    );
  }
}
