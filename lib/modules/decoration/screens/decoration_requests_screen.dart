// modules/decoration/screens/decoration_requests_screen.dart

import 'package:flutter/material.dart';
import '../services/decoration_service.dart';

class DecorationRequestsScreen extends StatefulWidget {
  const DecorationRequestsScreen({super.key});

  @override
  State<DecorationRequestsScreen> createState() =>
      _DecorationRequestsScreenState();
}

class _DecorationRequestsScreenState
    extends State<DecorationRequestsScreen> {
  List requests = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    requests = await DecorationService().fetchVendorRequests();
    setState(() {});
  }

  Future<void> update(String id, String status) async {
    await DecorationService().updateStatus(id, status);
    load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
      AppBar(title: const Text("Decoration Requests")),
      body: ListView.builder(
        itemCount: requests.length,
        itemBuilder: (context, index) {
          final r = requests[index];

          final name =
          r['decoration_name'];
          final email =
              r['users']?['email'] ?? "No User";
          final status = r['status'];

          return Card(
            margin: const EdgeInsets.all(10),
            child: ListTile(
              title: Text(name),
              subtitle: Text("Booked by: $email"),
              trailing: status == "pending"
                  ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.check,
                        color: Colors.green),
                    onPressed: () =>
                        update(r['id'], "approved"),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close,
                        color: Colors.red),
                    onPressed: () =>
                        update(r['id'], "cancelled"),
                  ),
                ],
              )
                  : Text(status.toUpperCase()),
            ),
          );
        },
      ),
    );
  }
}