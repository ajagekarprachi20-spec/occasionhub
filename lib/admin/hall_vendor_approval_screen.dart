import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HallVendorApprovalScreen extends StatefulWidget {
  const HallVendorApprovalScreen({super.key});

  @override
  State<HallVendorApprovalScreen> createState() => _HallVendorApprovalScreenState();
}

class _HallVendorApprovalScreenState extends State<HallVendorApprovalScreen> {

  final supabase = Supabase.instance.client;
  List requests = [];

  Future<void> loadRequests() async {
    final res = await supabase
        .from('hall_vendor_requests')
        .select()
        .eq('status', 'pending');

    setState(() => requests = res);
  }

  Future<void> approveVendor(Map req) async {

    // Update request status
    await supabase
        .from('hall_vendor_requests')
        .update({'status': 'approved'})
        .eq('id', req['id']);

    // Add into vendors table
    await supabase.from('vendors').upsert({
      'firebase_uid': req['firebase_uid'],
      'is_verified': true
    });

    loadRequests();
  }

  @override
  void initState() {
    super.initState();
    loadRequests();
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(title: const Text("Hall Vendor Approvals")),
      body: ListView.builder(
        itemCount: requests.length,
        itemBuilder: (c,i){
          final r = requests[i];

          return Card(
            child: ListTile(
              title: Text(r['hall_name']),
              subtitle: Text(r['owner_name']),
              trailing: ElevatedButton(
                onPressed: ()=> approveVendor(r),
                child: const Text("Approve"),
              ),
            ),
          );
        },
      ),
    );
  }
}
