import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/hall_service.dart';

class VendorRequestsScreen extends StatelessWidget {
  const VendorRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final supabase = Supabase.instance.client;

    return Scaffold(
      body: FutureBuilder(
        future: supabase
            .from('hall_requests')
            .select()
            .eq('vendor_uid', uid),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final requests = snapshot.data as List;

          if (requests.isEmpty) {
            return const Center(child: Text("No Requests"));
          }

          return ListView.builder(
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final req = requests[index];

              return Card(
                margin: const EdgeInsets.all(10),
                child: ListTile(
                  title: Text("Date: ${req['event_date']}"),
                  subtitle: Text("Status: ${req['status']}"),
                  trailing: req['status'] == 'pending'
                      ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.check, color: Colors.green),
                        onPressed: () async {
                          await HallService()
                              .updateRequest(req['id'], 'approved');
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        onPressed: () async {
                          await HallService()
                              .updateRequest(req['id'], 'cancelled');
                        },
                      ),
                    ],
                  )
                      : null,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
