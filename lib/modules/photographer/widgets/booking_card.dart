import 'package:flutter/material.dart';

class BookingCard extends StatelessWidget {
  final Map data;

  BookingCard(this.data);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text("Booking ID: ${data['id']}"),
      subtitle: Text("Status: ${data['status']}"),
    );
  }
}