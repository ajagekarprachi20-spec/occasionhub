import 'package:flutter/material.dart';
import '../services/decoration_service.dart';
import 'decoration_details_screen.dart';

class DecorationListScreen extends StatefulWidget {
  const DecorationListScreen({super.key});

  @override
  State<DecorationListScreen> createState() =>
      _DecorationListScreenState();
}

class _DecorationListScreenState
    extends State<DecorationListScreen> {
  List<Map<String, dynamic>> decorations = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final data = await DecorationService().fetchDecorations();
      decorations = List<Map<String, dynamic>>.from(data);
    } catch (e) {
      print("❌ Error: $e");
    }

    setState(() {
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Decorations")),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : decorations.isEmpty
          ? const Center(child: Text("No decorations found"))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: decorations.length,
        itemBuilder: (context, index) {
          final d = decorations[index];

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: Image.network(
                d['image_url']?.toString() ?? '',
                width: 50,
                height: 50,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.image);
                },
              ),
              title: Text(d['title']?.toString() ?? ''),
              subtitle: Text(
                "${d['theme'] ?? ''} • ${d['type'] ?? ''}",
              ),
              trailing: Text(
                "₹${d['price']?.toString() ?? '0'}",
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        DecorationDetailsScreen(
                          decoration: d,
                        ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}