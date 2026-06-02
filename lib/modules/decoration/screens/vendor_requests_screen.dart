import 'package:flutter/material.dart';
import '../services/decoration_service.dart';

class VendorRequestsScreen extends StatefulWidget {
  const VendorRequestsScreen({super.key});

  @override
  State<VendorRequestsScreen> createState() =>
      _VendorRequestsScreenState();
}

class _VendorRequestsScreenState
    extends State<VendorRequestsScreen> {

  List<Map<String, dynamic>> list = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  load() async {
    final data = await DecorationService().fetchVendorRequests();
    setState(() {
      list = data;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Decoration Requests")),

      body: list.isEmpty
          ? const Center(child: Text("No requests found"))
          : ListView.builder(
        itemCount: list.length,
        itemBuilder: (context, i) {
          final r = list[i];

          final name =
              r['decoration_name'] ?? "Unknown Decoration";
          final status = r['status'] ?? "pending";
          final date = r['event_date'] ?? "";

          return Card(
            margin:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: ListTile(
              title: Text(
                name,
                style: const TextStyle(
                    fontWeight: FontWeight.bold),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Date: $date"),
                  Text("Status: $status"),
                ],
              ),

              trailing: status == "pending"
                  ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.check,
                        color: Colors.green),
                    onPressed: () async {
                      try {
                        await DecorationService()
                            .updateStatus(r['id'], "approved");
                        load();
                      } catch (e) {
                        if (!mounted) {
                          return;
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(e.toString())),
                        );
                      }
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.close,
                        color: Colors.red),
                    onPressed: () async {
                      try {
                        await DecorationService()
                            .updateStatus(r['id'], "cancelled");
                        load();
                      } catch (e) {
                        if (!mounted) {
                          return;
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(e.toString())),
                        );
                      }
                    },
                  ),
                ],
              )
                  : Text(
                status,
                style: TextStyle(
                  color: status == "approved"
                      ? Colors.green
                      : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
