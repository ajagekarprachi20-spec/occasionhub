import 'package:flutter/material.dart';
import '../services/mehendi_service.dart';

class BookingRequestsScreen extends StatefulWidget {
  const BookingRequestsScreen({super.key});

  @override
  State<BookingRequestsScreen> createState() =>
      _BookingRequestsScreenState();
}

class _BookingRequestsScreenState extends State<BookingRequestsScreen> {
  final service = MehendiService();
  List bookings = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  load() async {
    bookings = await service.getVendorBookings();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Requests")),
      body: ListView(
        children: bookings.map((b) {
          return ListTile(
            title: Text("Status: ${b['status']}"),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.check, color: Colors.green),
                  onPressed: () {
                    service.updateBooking(b['id'], 'accepted');
                    load();
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.red),
                  onPressed: () {
                    service.updateBooking(b['id'], 'rejected');
                    load();
                  },
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}