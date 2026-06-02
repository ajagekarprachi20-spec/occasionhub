import 'package:flutter/material.dart';
import '../services/decoration_service.dart';

class VendorDecorationsScreen extends StatefulWidget {
  const VendorDecorationsScreen({super.key});

  @override
  State<VendorDecorationsScreen> createState() =>
      _VendorDecorationsScreenState();
}

class _VendorDecorationsScreenState
    extends State<VendorDecorationsScreen> {

  List<Map<String, dynamic>> list = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  load() async {
    final data = await DecorationService().fetchVendorDecorations();
    setState(() {
      list = data;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("My Decorations"),

        /// 🔔 REQUEST BUTTON (LIKE HALL)
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {
              Navigator.pushNamed(context, '/vendor_decoration_requests');
            },
          ),
        ],
      ),

      /// 📋 LIST
      body: list.isEmpty
          ? const Center(child: Text("No decorations added"))
          : ListView.builder(
        itemCount: list.length,
        itemBuilder: (context, i) {
          final d = list[i];

          return Card(
            margin: const EdgeInsets.all(10),
            child: ListTile(
              title: Text(
                d['title']?.toString() ?? "No Title",
                style: const TextStyle(
                    fontWeight: FontWeight.bold),
              ),
              subtitle: Text("₹${d['price']?.toString() ?? '0'}"),
            ),
          );
        },
      ),

      /// ➕ ADD BUTTON (LIKE HALL)
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.pushNamed(context, '/add_decoration');
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}