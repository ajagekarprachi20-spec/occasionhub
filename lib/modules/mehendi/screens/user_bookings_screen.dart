import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserBookingsScreen extends StatefulWidget {
  const UserBookingsScreen({super.key});

  @override
  State<UserBookingsScreen> createState() => _UserBookingsScreenState();
}

class _UserBookingsScreenState extends State<UserBookingsScreen> {
  final supabase = Supabase.instance.client;
  List bookings = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  load() async {
    final user = supabase.auth.currentUser;

    bookings = await supabase
        .from('mehendi_bookings')
        .select()
        .eq('user_id', user!.id);

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My Bookings")),
      body: ListView(
        children: bookings.map((b) {
          return ListTile(
            title: Text("Status: ${b['status']}"),
          );
        }).toList(),
      ),
    );
  }
}