import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/hall_service_v2.dart';

class BookingRequestsScreenV2 extends StatefulWidget {
  const BookingRequestsScreenV2({super.key});

  @override
  State<BookingRequestsScreenV2> createState() => _BookingRequestsScreenV2State();
}

class _BookingRequestsScreenV2State extends State<BookingRequestsScreenV2>
    with SingleTickerProviderStateMixin {
  final HallServiceV2 _service = HallServiceV2();

  late TabController _tabController;
  List<Map<String, dynamic>> requests = [];
  bool isLoading = true;
  String currentFilter = 'pending';
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        return;
      }

      setState(() {
        currentFilter = switch (_tabController.index) {
          0 => 'pending',
          1 => 'approved',
          _ => 'cancelled',
        };
      });
      fetchRequests();
    });
    fetchRequests();
  }

  Future<void> fetchRequests() async {
    setState(() => isLoading = true);
    try {
      requests = await _service.fetchVendorRequests(status: currentFilter);
      errorMessage = null;
    } catch (e) {
      errorMessage = e.toString();
      requests = [];
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> updateStatus(String id, String status) async {
    try {
      await _service.updateRequest(id, status);
      await fetchRequests();
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Color statusColor(String status) {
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
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Requests'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Approved'),
            Tab(text: 'Cancelled'),
          ],
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Unable to load requests.\n$errorMessage',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
          : requests.isEmpty
              ? const Center(child: Text('No requests found'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: requests.length,
                  itemBuilder: (context, index) {
                    final request = requests[index];
                    final eventDate = DateTime.tryParse(
                          (request['event_date'] ?? '').toString(),
                        ) ??
                        DateTime.now();
                    final status = (request['status'] ?? 'pending').toString();

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            blurRadius: 8,
                            color: Colors.grey.shade300,
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (request['hall_name'] ?? 'Unknown Hall').toString(),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Booked by: ${(request['user_email'] ?? 'Unknown User').toString()}',
                              style: const TextStyle(color: Colors.grey),
                            ),
                            const SizedBox(height: 8),
                            Text(DateFormat.yMMMMd().format(eventDate)),
                            const SizedBox(height: 8),
                            Text(
                              status.toUpperCase(),
                              style: TextStyle(
                                color: statusColor(status),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (status == 'pending')
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => updateStatus(
                                        request['id'].toString(),
                                        'approved',
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                      ),
                                      child: const Text('Approve'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => updateStatus(
                                        request['id'].toString(),
                                        'cancelled',
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red,
                                      ),
                                      child: const Text('Cancel'),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
