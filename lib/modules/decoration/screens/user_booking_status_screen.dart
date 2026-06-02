import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/decoration_service.dart';

class UserBookingStatusScreen extends StatefulWidget {
  const UserBookingStatusScreen({super.key});

  @override
  State<UserBookingStatusScreen> createState() =>
      _UserBookingStatusScreenState();
}

class _UserBookingStatusScreenState
    extends State<UserBookingStatusScreen> {

  List<Map<String, dynamic>> list = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      list = await DecorationService().fetchUserBookings();
      setState(() {});
    } catch (e) {
      print("Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My Bookings")),

      body: list.isEmpty
          ? const Center(child: Text("No bookings found"))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        itemBuilder: (context, index) {

          /// ✅ FIXED VARIABLE
          final booking = list[index];

          /// ✅ SAFE NAME
          final name =
          (booking['decoration_name'] ?? "Unknown Decoration")
              .toString();

          /// ✅ SAFE DATE
          DateTime date;
          try {
            date = booking['event_date'] != null
                ? DateTime.parse(booking['event_date'])
                : DateTime.now();
          } catch (e) {
            date = DateTime.now();
          }

          /// ✅ SAFE STATUS
          final status =
          (booking['status'] ?? "pending").toString();

          return Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            margin: const EdgeInsets.only(bottom: 12),

            child: ListTile(
              title: Text(name),

              subtitle: Text(
                DateFormat.yMMMMd().format(date),
              ),

              trailing: Text(
                status.toUpperCase(),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: status == "approved"
                      ? Colors.green
                      : status == "cancelled"
                      ? Colors.red
                      : Colors.orange,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}