import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CateringAddMenu extends StatefulWidget {
  const CateringAddMenu({super.key});

  @override
  State<CateringAddMenu> createState() => _CateringAddMenuState();
}

class _CateringAddMenuState extends State<CateringAddMenu> {
  final name = TextEditingController();
  final price = TextEditingController();
  String type = 'veg';

  Future<void> save() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    await Supabase.instance.client.from('catering_menu').insert({
      'vendor_id': uid,
      'item_name': name.text,
      'price': double.parse(price.text),
      'type': type,
    });

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Add Menu")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: "Item Name")),
          TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Price")),
          DropdownButton<String>(
            value: type,
            items: const [
              DropdownMenuItem(value: 'veg', child: Text("Veg")),
              DropdownMenuItem(value: 'nonveg', child: Text("Non-Veg")),
            ],
            onChanged: (v) => setState(() => type = v!),
          ),
          ElevatedButton(onPressed: save, child: const Text("Save"))
        ]),
      ),
    );
  }
}
