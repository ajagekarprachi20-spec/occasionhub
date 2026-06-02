import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CateringPackages extends StatefulWidget {
  const CateringPackages({super.key});

  @override
  State<CateringPackages> createState() => _CateringPackagesState();
}

class _CateringPackagesState extends State<CateringPackages> {
  final sb = Supabase.instance.client;
  bool isVendor = false;
  List packages = [];

  @override
  void initState() {
    super.initState();
    loadPackages();
  }

  Future<void> loadPackages() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    final role = await sb
        .from('users')
        .select('role')
        .eq('firebase_uid', uid)
        .single();

    isVendor = role['role'] == 'screens';

    packages = await sb
        .from('catering_packages')
        .select()
        .order('created_at', ascending: false);

    setState(() {});
  }

  Future<void> deletePackage(String id) async {
    await sb.from('catering_packages').delete().eq('id', id);
    loadPackages();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Catering Packages")),
      floatingActionButton: isVendor
          ? FloatingActionButton(
        onPressed: () =>
            Navigator.pushNamed(context, '/catering_add_package')
                .then((_) => loadPackages()),
        child: const Icon(Icons.add),
      )
          : null,
      body: ListView.builder(
        itemCount: packages.length,
        itemBuilder: (_, i) {
          final p = packages[i];
          return Card(
            margin: const EdgeInsets.all(12),
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p['package_name'],
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text("🎉 Event: ${p['event_type']}"),
                  Text("🍽 Food: ${p['food_type']}"),
                  Text("👥 People: ${p['people_count']}"),
                  const SizedBox(height: 6),
                  Text(
                    "₹ ${p['price']}",
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.green),
                  ),
                  if (isVendor)
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => deletePackage(p['id']),
                      ),
                    )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
