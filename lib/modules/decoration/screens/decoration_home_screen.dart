import 'package:flutter/material.dart';
import '../services/decoration_service.dart';

class DecorationHomeScreen extends StatefulWidget {
  final String role;

  const DecorationHomeScreen({super.key, required this.role});

  @override
  State<DecorationHomeScreen> createState() =>
      _DecorationHomeScreenState();
}

class _DecorationHomeScreenState
    extends State<DecorationHomeScreen> {
  List list = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    print("🔥 Decoration Screen Role: ${widget.role}");
    load(); // ✅ FIX: CALL LOAD
  }

  Future<void> load() async {
    try {
      list = await DecorationService().fetchDecorations();
      print("🔥 Decorations loaded: $list");
    } catch (e) {
      print("❌ Error loading decorations: $e");
    }

    setState(() {
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Decorations"),
        actions: widget.role == "decoration"
            ? [
          IconButton(
            icon: const Icon(Icons.add_business),
            onPressed: () {
              Navigator.pushNamed(context, '/add_decoration')
                  .then((_) => load()); // 🔄 refresh after add
            },
          ),
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {
              Navigator.pushNamed(context, '/vendor_requests');
            },
          ),
        ]
            : [
          IconButton(
            icon: const Icon(Icons.book),
            onPressed: () {
              Navigator.pushNamed(
                  context, '/user_decoration_bookings');
            },
          ),
        ],
      ),

      /// 🔥 BODY
        body: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final d = list[index];

            return GestureDetector(
              onTap: () {
                Navigator.pushNamed(
                  context,
                  '/decoration_details',
                  arguments: d,
                );
              },
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                margin: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    /// 🖼 IMAGE
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(14),
                      ),
                      child: SizedBox(
                        height: 180,
                        width: double.infinity,
                        child: Image.network(
                          d['image_url']?.toString() ?? '',
                          fit: BoxFit.cover,
                         // 🔥 IMPORTANT
                          errorBuilder: (_, __, ___) => Container(
                            color: Colors.grey[300],
                            child: const Icon(Icons.image, size: 50),
                          ),
                        ),
                      ),
                    ),

                    /// 📄 DETAILS
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(d['title']?.toString() ?? "No Title",
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 5),

                      Text(
                        "${d['theme'] ?? ''} • ${d['type'] ?? ''}",
                            style: const TextStyle(color: Colors.grey),
                          ),

                          const SizedBox(height: 5),

                        Text(
                          "₹${d['price']?.toString() ?? '0'}",
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        )
    );
  }
}