// modules/decoration/screens/decoration_booking_screen.dart

import 'package:flutter/material.dart';
import '../services/decoration_service.dart';

class DecorationBookingScreen extends StatefulWidget {
  const DecorationBookingScreen({super.key});

  @override
  State<DecorationBookingScreen> createState() =>
      _DecorationBookingScreenState();
}

class _DecorationBookingScreenState
    extends State<DecorationBookingScreen> {
  List bookings = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    bookings = await DecorationService().fetchUserBookings();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
      AppBar(title: const Text("My Decoration Bookings")),
      body: ListView.builder(
        itemCount: bookings.length,
        itemBuilder: (context, index) {
          final b = bookings[index];

          final name = b['decorations']?['title'] ?? "No Name";
          final theme = b['decorations']?['theme'] ?? "";
          final status = b['status'];

          return Card(
            child: ListTile(
              title: Text(name),
              subtitle: Text(theme),
              trailing: Text(status.toUpperCase()),
            ),
          );
        },
      ),
    );
  }
}