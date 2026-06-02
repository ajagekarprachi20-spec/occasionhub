import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CateringBookings extends StatefulWidget {
  const CateringBookings({super.key});

  @override
  State<CateringBookings> createState() => _CateringBookingsState();
}

class _CateringBookingsState extends State<CateringBookings> {
  final _eventType = TextEditingController();
  final _guestCount = TextEditingController();
  DateTime? _eventDate;
  bool _loading = false;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _eventDate = picked);
    }
  }

  Future<void> _submitBooking() async {
    if (_eventType.text.trim().isEmpty ||
        _guestCount.text.trim().isEmpty ||
        _eventDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;

      await Supabase.instance.client.from('catering_bookings').insert({
        'event_type': _eventType.text.trim(),
        'guest_count': int.parse(_guestCount.text.trim()),
        'event_date': _eventDate!.toIso8601String(),
        'user_id': user?.id,
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      });

      _eventType.clear();
      _guestCount.clear();
      setState(() => _eventDate = null);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking submitted successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Booking failed: $e')),
      );
    }

    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _eventType.dispose();
    _guestCount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catering Booking'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          elevation: 4,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _eventType,
                  decoration: const InputDecoration(
                    labelText: 'Event Type',
                    prefixIcon: Icon(Icons.event),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _guestCount,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Number of Guests',
                    prefixIcon: Icon(Icons.people),
                  ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Event Date',
                      prefixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Text(
                      _eventDate == null
                          ? 'Select date'
                          : _eventDate!.toLocal().toString().split(' ')[0],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _submitBooking,
                    child: _loading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                      'Submit Booking',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
