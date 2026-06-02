import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/hall_service_v2.dart';

class HallBookingStatusScreen extends StatefulWidget {
  const HallBookingStatusScreen({super.key});

  @override
  State<HallBookingStatusScreen> createState() => _HallBookingStatusScreenState();
}

class _HallBookingStatusScreenState extends State<HallBookingStatusScreen> {
  final HallServiceV2 _service = HallServiceV2();

  List<Map<String, dynamic>> bookings = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    setState(() => isLoading = true);
    try {
      bookings = await _service.fetchUserBookings();
      errorMessage = null;
    } catch (e) {
      errorMessage = e.toString();
      bookings = [];
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'approved':
        return Colors.green;
      case 'cancelled':
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Bookings')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Unable to load bookings.\n$errorMessage',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
          : bookings.isEmpty
              ? const Center(child: Text('No bookings found'))
              : RefreshIndicator(
                  onRefresh: _loadBookings,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: bookings.length,
                    itemBuilder: (context, index) {
                      final booking = bookings[index];
                      final date = DateTime.tryParse(
                            (booking['event_date'] ?? '').toString(),
                          ) ??
                          DateTime.now();
                      final status = (booking['status'] ?? 'pending').toString();

                      return Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          title: Text((booking['hall_name'] ?? 'Hall').toString()),
                          subtitle: Text(DateFormat.yMMMMd().format(date)),
                          trailing: Text(
                            status.toUpperCase(),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _statusColor(status),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
