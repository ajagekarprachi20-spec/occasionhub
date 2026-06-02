import 'package:flutter/material.dart';
import '../services/mehendi_service.dart';
import 'user_bookings_screen.dart';

class MehendiUserScreen extends StatefulWidget {
  const MehendiUserScreen({super.key});

  @override
  State<MehendiUserScreen> createState() => _MehendiUserScreenState();
}

class _MehendiUserScreenState extends State<MehendiUserScreen> {
  final service = MehendiService();

  List posts = [];
  List packages = [];

  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future loadData() async {
    try {
      final p = await service.getPosts();
      final pkg = await service.getPackages();

      setState(() {
        posts = p;
        packages = pkg;
        loading = false;
      });
    } catch (e) {
      setState(() => loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  Future likePost(String postId) async {
    await service.likePost(postId);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Liked ❤️")),
    );
  }

  Future bookPackage(String packageId, String vendorId) async {
    await service.bookPackage(packageId, vendorId);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Booking Requested ✅")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Mehendi"),
        actions: [
          IconButton(
            icon: const Icon(Icons.book),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const UserBookingsScreen(),
                ),
              );
            },
          )
        ],
      ),

      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: loadData,
        child: ListView(
          padding: const EdgeInsets.all(10),
          children: [

            // ---------------- POSTS ----------------
            const Text(
              "Mehendi Designs",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            if (posts.isEmpty)
              const Center(child: Text("No posts available")),

            ...posts.map((p) => Card(
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.network(
                    p['image_url'] ?? "",
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                    const Icon(Icons.image, size: 100),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text(p['caption'] ?? ""),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.favorite_border),
                        onPressed: () => likePost(p['id']),
                      ),
                    ],
                  )
                ],
              ),
            )),

            const SizedBox(height: 20),

            // ---------------- PACKAGES ----------------
            const Text(
              "Packages",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            if (packages.isEmpty)
              const Center(child: Text("No packages available")),

            ...packages.map((pkg) => Card(
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: ListTile(
                title: Text(pkg['title'] ?? ""),
                subtitle: Text(
                  "₹${pkg['price']}\n${pkg['description'] ?? ""}",
                ),
                isThreeLine: true,
                trailing: ElevatedButton(
                  child: const Text("Book"),
                  onPressed: () => bookPackage(
                    pkg['id'],
                    pkg['vendor_id'],
                  ),
                ),
              ),
            )),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}