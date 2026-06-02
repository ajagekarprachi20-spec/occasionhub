import 'package:flutter/material.dart';

import '../../photographer/models/booking_model.dart';
import '../../photographer/widgets/photography_booking_card.dart';
import '../services/personal_service_realtime_service.dart';

class PersonalServiceRealtimeBookingScreen extends StatefulWidget {
  final String serviceKey;

  const PersonalServiceRealtimeBookingScreen({
    super.key,
    required this.serviceKey,
  });

  @override
  State<PersonalServiceRealtimeBookingScreen> createState() =>
      _PersonalServiceRealtimeBookingScreenState();
}

class _PersonalServiceRealtimeBookingScreenState
    extends State<PersonalServiceRealtimeBookingScreen> {
  late final PersonalServiceRealtimeService service;
  List<BookingModel> bookings = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    service = PersonalServiceRealtimeService(widget.serviceKey);
    _load();
  }

  Future<void> _load() async {
    final fetched = await service.fetchUserBookings();

    if (!mounted) {
      return;
    }

    setState(() {
      bookings = fetched;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Bookings')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : bookings.isEmpty
              ? const Center(child: Text('No bookings found'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: bookings.length,
                    itemBuilder: (context, index) {
                      return PhotographyBookingCard(booking: bookings[index]);
                    },
                  ),
                ),
    );
  }
}

class PersonalServiceRealtimeRequestsScreen extends StatefulWidget {
  final String serviceKey;

  const PersonalServiceRealtimeRequestsScreen({
    super.key,
    required this.serviceKey,
  });

  @override
  State<PersonalServiceRealtimeRequestsScreen> createState() =>
      _PersonalServiceRealtimeRequestsScreenState();
}

class _PersonalServiceRealtimeRequestsScreenState
    extends State<PersonalServiceRealtimeRequestsScreen>
    with SingleTickerProviderStateMixin {
  late final PersonalServiceRealtimeService service;
  late TabController _tabController;
  List<BookingModel> requests = [];
  bool isLoading = true;
  String currentFilter = 'pending';

  @override
  void initState() {
    super.initState();
    service = PersonalServiceRealtimeService(widget.serviceKey);
    _tabController = TabController(length: 3, vsync: this)
      ..addListener(() {
        if (!_tabController.indexIsChanging) {
          return;
        }

        setState(() {
          currentFilter = switch (_tabController.index) {
            0 => 'pending',
            1 => 'approved',
            _ => 'rejected',
          };
        });

        _load();
      });
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => isLoading = true);

    final fetched = await service.fetchVendorRequests(status: currentFilter);

    if (!mounted) {
      return;
    }

    setState(() {
      requests = fetched;
      isLoading = false;
    });
  }

  Future<void> _updateStatus(String id, String status) async {
    try {
      await service.updateBookingStatus(id, status);
      await _load();
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vendor Requests'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Approved'),
            Tab(text: 'Rejected'),
          ],
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : requests.isEmpty
              ? const Center(child: Text('No requests found'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: requests.length,
                    itemBuilder: (context, index) {
                      final request = requests[index];
                      return PhotographyBookingCard(
                        booking: request,
                        actions: request.status == 'pending'
                            ? [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () =>
                                        _updateStatus(request.id, 'approved'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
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
                                    ),
                                    child: const Text('Reject'),
                                  ),
                                ),
                              ]
                            : const [],
                      );
                    },
                  ),
                ),
    );
  }
}
