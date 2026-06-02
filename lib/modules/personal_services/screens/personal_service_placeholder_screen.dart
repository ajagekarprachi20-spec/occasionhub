import 'package:flutter/material.dart';

class PersonalServicePlaceholderScreen extends StatelessWidget {
  final String title;
  final Color color;
  final IconData icon;
  final bool isVendor;

  const PersonalServicePlaceholderScreen({
    super.key,
    required this.title,
    required this.color,
    required this.icon,
    required this.isVendor,
  });

  @override
  Widget build(BuildContext context) {
    final subtitle = isVendor
        ? 'Vendor tools for $title will appear here.'
        : 'Available $title packages and bookings will appear here.';

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: color,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: color.withOpacity(0.15),
                child: Icon(icon, size: 40, color: color),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
