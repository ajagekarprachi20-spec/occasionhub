import 'package:flutter/material.dart';

import 'personal_service_content.dart';

class PersonalServiceBookingScreen extends StatelessWidget {
  final String serviceKey;
  final String title;
  final Color color;

  const PersonalServiceBookingScreen({
    super.key,
    required this.serviceKey,
    required this.title,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings'),
        backgroundColor: color,
      ),
      body: ValueListenableBuilder<int>(
        valueListenable: PersonalServiceContent.changeCounter,
        builder: (context, _, __) {
          final bookings = PersonalServiceContent.bookings(serviceKey, false);

          if (bookings.isEmpty) {
            return const Center(child: Text('No bookings found'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: bookings.length,
            itemBuilder: (context, index) {
              final booking = bookings[index];
              final statusColor =
                  PersonalServiceContent.statusColor(booking.status);

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        booking.packageTitle,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('Service: $title'),
                      const SizedBox(height: 4),
                      Text('Event date: ${booking.eventDate}'),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          booking.status.toUpperCase(),
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class PersonalServiceRequestsScreen extends StatefulWidget {
  final String serviceKey;
  final Color color;

  const PersonalServiceRequestsScreen({
    super.key,
    required this.serviceKey,
    required this.color,
  });

  @override
  State<PersonalServiceRequestsScreen> createState() =>
      _PersonalServiceRequestsScreenState();
}

class _PersonalServiceRequestsScreenState
    extends State<PersonalServiceRequestsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late List<PersonalServiceBooking> allRequests;
  String currentFilter = 'pending';

  @override
  void initState() {
    super.initState();
    _reloadRequests();
    _tabController = TabController(length: 3, vsync: this)
      ..addListener(() {
        if (_tabController.indexIsChanging) return;
        setState(() {
          currentFilter = switch (_tabController.index) {
            0 => 'pending',
            1 => 'approved',
            _ => 'rejected',
          };
        });
      });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _reloadRequests() {
    allRequests = PersonalServiceContent.bookings(widget.serviceKey, true);
  }

  void _updateStatus(String bookingId, String status) {
    PersonalServiceContent.updateBookingStatus(
      key: widget.serviceKey,
      bookingId: bookingId,
      status: status,
    );
    setState(_reloadRequests);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vendor Requests'),
        backgroundColor: widget.color,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Approved'),
            Tab(text: 'Rejected'),
          ],
        ),
      ),
      body: ValueListenableBuilder<int>(
        valueListenable: PersonalServiceContent.changeCounter,
        builder: (context, _, __) {
          _reloadRequests();
          final filtered = allRequests
              .where((item) => item.status == currentFilter)
              .toList(growable: false);

          if (filtered.isEmpty) {
            return const Center(child: Text('No requests found'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final request = filtered[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.personName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(request.packageTitle),
                      const SizedBox(height: 4),
                      Text('Event date: ${request.eventDate}'),
                      if (request.status == 'pending') ...[
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () =>
                                    _updateStatus(request.id, 'approved'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Approve'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () =>
                                    _updateStatus(request.id, 'rejected'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Reject'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
