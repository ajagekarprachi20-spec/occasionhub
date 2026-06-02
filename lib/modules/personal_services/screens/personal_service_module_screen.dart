import 'package:flutter/material.dart';

import 'personal_service_realtime_list_screen.dart';
import 'personal_service_realtime_status_screen.dart';

class PersonalServiceModuleScreen extends StatelessWidget {
  final String serviceKey;
  final String title;
  final Color color;
  final IconData icon;
  final bool isVendor;

  const PersonalServiceModuleScreen({
    super.key,
    required this.serviceKey,
    required this.title,
    required this.color,
    required this.icon,
    required this.isVendor,
  });

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('$title Module'),
          backgroundColor: color,
          bottom: TabBar(
            tabs: [
              const Tab(text: 'Packages'),
              Tab(text: isVendor ? 'Requests' : 'Bookings'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            PersonalServiceRealtimeListScreen(
              serviceKey: serviceKey,
              title: title,
              isVendor: isVendor,
            ),
            isVendor
                ? PersonalServiceRealtimeRequestsScreen(
                    serviceKey: serviceKey,
                  )
                : PersonalServiceRealtimeBookingScreen(
                    serviceKey: serviceKey,
                  ),
          ],
        ),
      ),
    );
  }
}
