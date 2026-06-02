import 'package:flutter/material.dart';

import '../services/hall_service_v2.dart';
import 'booking_requests_screen_v2.dart';
import 'hall_booking_status_screen.dart';
import 'hall_list_screen_v2.dart';

class HallHomeScreen extends StatefulWidget {
  const HallHomeScreen({super.key});

  @override
  State<HallHomeScreen> createState() => _HallHomeScreenState();
}

class _HallHomeScreenState extends State<HallHomeScreen> {
  final HallServiceV2 _service = HallServiceV2();
  String _role = 'user';

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    String role = 'user';
    try {
      role = await _service.fetchRole();
    } catch (_) {}
    if (!mounted) {
      return;
    }
    setState(() => _role = role);
  }

  @override
  Widget build(BuildContext context) {
    final requestLabel = _role == 'hall' ? 'Requests' : 'My Bookings';

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Hall Module'),
          bottom: TabBar(
            tabs: [
              const Tab(text: 'Halls'),
              Tab(text: requestLabel),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            const HallListScreenV2(),
            _role == 'hall'
                ? const BookingRequestsScreenV2()
                : const HallBookingStatusScreen(),
          ],
        ),
      ),
    );
  }
}
