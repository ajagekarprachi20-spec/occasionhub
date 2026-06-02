import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/hall_service.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final supabase = Supabase.instance.client;

  List bookings = [];
  String role = "user";

  @override
  void initState() {
    super.initState();
    loadData();
  }

  // 🔥 LOAD ROLE + BOOKINGS
  Future<void> loadData() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    try {
      // ✅ FIX: use firebase_uid (NOT id)
      final userData = await supabase
          .from('users')
          .select('role')
          .eq('firebase_uid', user.uid)
          .maybeSingle();

      role = userData?['role']?.toString() ?? "user";

      // ✅ FETCH BOOKINGS
      if (role == "user") {
        bookings = await HallService().fetchUserBookings();
      } else {
        bookings = await HallService().fetchVendorRequests();
      }

      bookings = bookings ?? [];

      print("BOOKINGS: $bookings");

      setState(() {});
    } catch (e) {
      print("Error: $e");
    }
  }

  // 🔥 UPDATE STATUS
  Future<void> updateStatus(String id, String status) async {
    try {
      await HallService().updateRequest(id, status);
      loadData();
    } catch (e) {
      print("Update Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          role == "user" ? "My Bookings" : "Booking Requests",
        ),
      ),

      body: bookings.isEmpty
          ? const Center(child: Text("No data found"))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: bookings.length,
        itemBuilder: (context, index) {
          final booking = bookings[index] ?? {};

          // ✅ SAFE VALUES
          final hallName =
              booking['hall_name']?.toString() ?? "Hall";

          final status =
              booking['status']?.toString() ?? "pending";

          // ✅ SAFE DATE PARSE
          DateTime date;
          try {
            date = booking['event_date'] != null
                ? DateTime.parse(
                booking['event_date'].toString())
                : DateTime.now();
          } catch (e) {
            date = DateTime.now();
          }

          final bookingId =
              booking['id']?.toString() ?? "";

          return Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              title: Text(hallName),

              subtitle: Text(
                DateFormat.yMMMMd().format(date),
              ),

              // 🔥 USER VIEW
              trailing: role == "user"
                  ? Text(
                status.toUpperCase(),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: status == "approved"
                      ? Colors.green
                      : status == "cancelled"
                      ? Colors.red
                      : Colors.orange,
                ),
              )

              // 🔥 VENDOR VIEW
                  : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (status == "pending") ...[
                    IconButton(
                      icon: const Icon(Icons.check,
                          color: Colors.green),
                      onPressed: bookingId.isEmpty
                          ? null
                          : () => updateStatus(
                          bookingId, "approved"),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close,
                          color: Colors.red),
                      onPressed: bookingId.isEmpty
                          ? null
                          : () => updateStatus(
                          bookingId, "cancelled"),
                    ),
                  ] else
                    Text(
                      status.toUpperCase(),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: status == "approved"
                            ? Colors.green
                            : Colors.red,
                      ),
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