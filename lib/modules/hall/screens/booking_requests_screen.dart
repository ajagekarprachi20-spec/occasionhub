import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BookingRequestsScreen extends StatefulWidget {
  const BookingRequestsScreen({super.key});

  @override
  State<BookingRequestsScreen> createState() =>
      _BookingRequestsScreenState();
}

class _BookingRequestsScreenState
    extends State<BookingRequestsScreen>
    with SingleTickerProviderStateMixin {
  final supabase = Supabase.instance.client;

  late TabController _tabController;
  List<dynamic> requests = [];
  bool isLoading = true;
  String currentFilter = "pending";

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 3, vsync: this);

    _tabController.addListener(() {
      setState(() {
        if (_tabController.index == 0) {
          currentFilter = "pending";
        } else if (_tabController.index == 1) {
          currentFilter = "approved";
        } else {
          currentFilter = "cancelled";
        }
      });
      fetchRequests();
    });

    fetchRequests();
  }

  Future<void> fetchRequests() async {
    final user = FirebaseAuth.instance.currentUser!;
    setState(() => isLoading = true);

    final response = await supabase
        .from('hall_requests')
        .select()
        .eq('vendor_uid', user.uid)
        .eq('status', currentFilter)
        .order('created_at', ascending: false);

    setState(() {
      requests = response;
      isLoading = false;
    });
  }

  Future<void> updateStatus(String id, String status) async {
    await supabase
        .from('hall_requests')
        .update({'status': status})
        .eq('id', id);

    fetchRequests();
  }

  Color statusColor(String status) {
    switch (status) {
      case "approved":
        return Colors.green;
      case "cancelled":
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Booking Requests"),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: "Pending"),
            Tab(text: "Approved"),
            Tab(text: "Cancelled"),
          ],
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : requests.isEmpty
          ? const Center(child: Text("No requests found"))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: requests.length,
        itemBuilder: (context, index) {
          final request = requests[index];

          // ✅ SAFE DATA
          final hallName = request['hall_name'] ?? "Unknown Hall";
          final userEmail = request['user_email'] ?? "Unknown User";

          final date = request['event_date'] != null
              ? DateTime.parse(request['event_date'])
              : DateTime.now();

          final status = request['status'] ?? "pending";

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  blurRadius: 8,
                  color: Colors.grey.shade300,
                )
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // ✅ Hall Name
                  Text(
                    hallName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    "Booked by: $userEmail",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),

                  // ✅ Date
                  Text(
                    DateFormat.yMMMMd().format(
                      DateTime.parse(request['event_date']),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // ✅ Status
                  Text(
                    request['status'].toUpperCase(),
                    style: TextStyle(
                      color: statusColor(request['status']),
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  // ✅ Buttons (only if pending)
                  if (request['status'] == "pending")
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () =>
                                updateStatus(request['id'], "approved"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                            ),
                            child: const Text("Approve"),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () =>
                                updateStatus(request['id'], "cancelled"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                            ),
                            child: const Text("Cancel"),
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