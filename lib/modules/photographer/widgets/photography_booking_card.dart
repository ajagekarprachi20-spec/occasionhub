import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/booking_model.dart';

class PhotographyBookingCard extends StatelessWidget {
  final BookingModel booking;
  final List<Widget> actions;

  const PhotographyBookingCard({
    super.key,
    required this.booking,
    this.actions = const [],
  });

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'accepted':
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
    final formattedDate = booking.date != null
        ? DateFormat.yMMMMd().format(booking.date!)
        : 'Date not available';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade300,
            blurRadius: 8,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              booking.photographyTitle.isEmpty
                  ? 'Photography Package'
                  : booking.photographyTitle,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text('Event date: $formattedDate'),
            const SizedBox(height: 8),
            Text(
              booking.status.toUpperCase(),
              style: TextStyle(
                color: _statusColor(booking.status),
                fontWeight: FontWeight.bold,
              ),
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(children: actions),
            ],
          ],
        ),
      ),
    );
  }
}
