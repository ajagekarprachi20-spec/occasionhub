import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CateringAddPackage extends StatefulWidget {
  const CateringAddPackage({super.key});

  @override
  State<CateringAddPackage> createState() => _CateringAddPackageState();
}

class _CateringAddPackageState extends State<CateringAddPackage> {
  final name = TextEditingController();
  final people = TextEditingController();
  final price = TextEditingController();

  String eventType = 'Wedding';
  String foodType = 'Veg';

  Future<void> savePackage() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    await Supabase.instance.client.from('catering_packages').insert({
      'vendor_id': uid,
      'package_name': name.text,
      'event_type': eventType,
      'food_type': foodType,
      'people_count': int.parse(people.text),
      'price': double.parse(price.text),
    });

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Add Catering Package")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: "Package Name"),
            ),
            const SizedBox(height: 10),

            DropdownButtonFormField(
              value: eventType,
              items: const [
                DropdownMenuItem(value: 'Wedding', child: Text('Wedding')),
                DropdownMenuItem(value: 'Birthday', child: Text('Birthday')),
                DropdownMenuItem(value: 'Corporate', child: Text('Corporate')),
                DropdownMenuItem(value: 'Engagement', child: Text('Engagement')),
              ],
              onChanged: (v) => setState(() => eventType = v!),
              decoration: const InputDecoration(labelText: "Event Type"),
            ),

            const SizedBox(height: 10),

            DropdownButtonFormField(
              value: foodType,
              items: const [
                DropdownMenuItem(value: 'Veg', child: Text('Veg')),
                DropdownMenuItem(value: 'Non-Veg', child: Text('Non-Veg')),
                DropdownMenuItem(value: 'Both', child: Text('Veg & Non-Veg')),
              ],
              onChanged: (v) => setState(() => foodType = v!),
              decoration: const InputDecoration(labelText: "Food Type"),
            ),

            const SizedBox(height: 10),

            TextField(
              controller: people,
              keyboardType: TextInputType.number,
              decoration:
              const InputDecoration(labelText: "Number of People"),
            ),

            const SizedBox(height: 10),

            TextField(
              controller: price,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Total Price"),
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: savePackage,
              child: const Text("Save Package"),
            )
          ]),
        ),
      ),
    );
  }
}
