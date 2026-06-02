import 'package:flutter/material.dart';
import 'add_mehendi_post.dart';
import 'add_package_screen.dart';
import 'booking_requests_screen.dart';

class MehendiVendorScreen extends StatelessWidget {
  const MehendiVendorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Mehendi Vendor"),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const BookingRequestsScreen(),
                ),
              );
            },
          ),
        ],
      ),

      body: const Center(
        child: Text("Manage your Mehendi services"),
      ),

      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [

          FloatingActionButton(
            heroTag: "post",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AddMehendiPost(),
                ),
              );
            },
            child: const Icon(Icons.add_photo_alternate),
          ),

          const SizedBox(height: 12),

          FloatingActionButton(
            heroTag: "package",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AddPackageScreen(),
                ),
              );
            },
            child: const Icon(Icons.add_box),
          ),
        ],
      ),
    );
  }
}