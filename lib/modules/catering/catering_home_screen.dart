import 'package:flutter/material.dart';

import 'catering_bookings_screen.dart';
import 'catering_packages_screen.dart';
import 'catering_service_v2.dart';

class CateringHomeScreen extends StatefulWidget {
  const CateringHomeScreen({super.key});

  @override
  State<CateringHomeScreen> createState() => _CateringHomeScreenState();
}

class _CateringHomeScreenState extends State<CateringHomeScreen> {
  final CateringServiceV2 service = CateringServiceV2();
  String role = 'user';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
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

    setState(() {
      role = fetchedRole;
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

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Catering Module'),
          bottom: TabBar(
            tabs: [
              const Tab(text: 'Packages'),
              Tab(text: role == 'catering' ? 'Requests' : 'Bookings'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            CateringPackagesScreen(),
            CateringBookingsScreen(),
          ],
        ),
      ),
    );
  }
}
