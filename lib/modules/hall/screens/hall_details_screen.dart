import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/hall_service.dart';

class HallDetailsScreen extends StatefulWidget {
  final dynamic hall;

  const HallDetailsScreen({super.key, required this.hall});

  @override
  State<HallDetailsScreen> createState() => _HallDetailsScreenState();
}

class _HallDetailsScreenState extends State<HallDetailsScreen> {
  DateTime? selectedDate;
  bool loading = false;
  String role = 'user';

  @override
  void initState() {
    super.initState();
    getRole();
  }

  Future<void> getRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }

    final data = await Supabase.instance.client
        .from('users')
        .select('role')
        .eq('id', user.uid)
        .maybeSingle();

    if (!mounted) {
      return;
    }

    setState(() {
      role = (data?['role'] ?? 'user').toString();
    });
  }

  Future<void> bookHall() async {
    if (selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select date first')),
      );
      return;
    }

    setState(() => loading = true);

    try {
      await HallService().sendRequest(
        hallId: widget.hall.id,
        vendorUid: widget.hall.vendorUid,
        eventDate: selectedDate!,
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request sent successfully')), 
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> _openGps() async {
    final location = widget.hall.location.toString().trim();
    if (location.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location not available for GPS')), 
      );
      return;
    }

    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(location)}',
    );

    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final hall = widget.hall;

    return Scaffold(
      appBar: AppBar(
        title: Text(hall.name),
        actions: [
          IconButton(
            tooltip: 'Open GPS',
            onPressed: _openGps,
            icon: const Icon(Icons.location_on_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.network(
              hall.imageUrl,
              height: 220,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hall.name,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.place_outlined, size: 18),
              const SizedBox(width: 6),
              Expanded(child: Text(hall.location)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '?${hall.price.toStringAsFixed(0)}',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 6),
          Text('Capacity: ${hall.capacity} guests'),
          const SizedBox(height: 12),
          Text(hall.description),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _openGps,
            icon: const Icon(Icons.navigation_outlined),
            label: const Text('Open GPS Directions'),
          ),
          const SizedBox(height: 20),
          if (role == 'user')
            ElevatedButton(
              onPressed: () async {
                final date = await showDatePicker(
                  context: context,
                  firstDate: DateTime.now(),
                  lastDate: DateTime(2100),
                  initialDate: DateTime.now(),
                );

                if (date != null) {
                  setState(() => selectedDate = date);
                }
              },
              child: Text(
                selectedDate == null
                    ? 'Select Event Date'
                    : selectedDate.toString().split(' ').first,
              ),
            ),
          const SizedBox(height: 16),
          if (role == 'user')
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: loading ? null : bookHall,
                child: loading
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Send Booking Request'),
              ),
            ),
        ],
      ),
    );
  }
}
