import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../widgets/booking_date_picker_dialog.dart';
import '../services/decoration_service.dart';

class DecorationDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> decoration;

  const DecorationDetailsScreen({
    super.key,
    required this.decoration,
  });

  @override
  State<DecorationDetailsScreen> createState() =>
      _DecorationDetailsScreenState();
}

class _DecorationDetailsScreenState extends State<DecorationDetailsScreen> {
  final DecorationService _service = DecorationService();

  DateTime? selectedDate;
  Set<DateTime> unavailableDates = {};
  bool isLoading = false;
  bool isLoadingAvailability = true;

  @override
  void initState() {
    super.initState();
    _loadUnavailableDates();
  }

  Future<void> _loadUnavailableDates() async {
    final dates = await _service.fetchUnavailableDates(
      vendorUid: (widget.decoration['vendor_uid'] ?? '').toString(),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      unavailableDates = dates;
      isLoadingAvailability = false;
    });
  }

  Future<void> pickDate() async {
    if (isLoadingAvailability) {
      return;
    }

    final picked = await showBookingDatePickerDialog(
      context: context,
      title: 'Select Decoration Event Date',
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
      unavailableDates: unavailableDates,
      initialDate: selectedDate != null && !_isUnavailableDate(selectedDate!)
          ? selectedDate
          : _firstAvailableDate(),
    );

    if (picked != null && mounted) {
      setState(() => selectedDate = picked);
    }
  }

  Future<void> sendRequest() async {
    final user = FirebaseAuth.instance.currentUser;
    print('CURRENT UID: ${user?.uid}');

    if (selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select date first')),
      );
      return;
    }

    if (widget.decoration['vendor_uid'] == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vendor not available')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      await _service.sendRequest(
        decorationId: widget.decoration['id'].toString(),
        vendorUid: widget.decoration['vendor_uid'].toString(),
        date: selectedDate!,
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request sent successfully')),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  bool _isUnavailableDate(DateTime date) {
    return unavailableDates.contains(_dateOnly(date));
  }

  DateTime _firstAvailableDate() {
    var date = _dateOnly(DateTime.now());
    while (_isUnavailableDate(date)) {
      date = date.add(const Duration(days: 1));
    }
    return date;
  }

  DateTime _dateOnly(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }

  @override
  Widget build(BuildContext context) {
    final decoration = widget.decoration;

    return Scaffold(
      appBar: AppBar(title: const Text('Decoration Details')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(20),
              ),
              child: SizedBox(
                height: 240,
                width: double.infinity,
                child: Image.network(
                  decoration['image_url']?.toString() ?? '',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) {
                    return Container(
                      color: Colors.grey[300],
                      child: const Center(
                        child: Icon(Icons.image, size: 50),
                      ),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    decoration['title']?.toString() ?? 'No Title',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${decoration['theme'] ?? ''} • ${decoration['type'] ?? ''}',
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Rs. ${(decoration['price'] ?? 0).toString()}',
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.green,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(decoration['description']?.toString() ?? ''),
                  const SizedBox(height: 20),
                  if (unavailableDates.isNotEmpty) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.event_busy_outlined,
                              color: Colors.red,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${unavailableDates.length} approved date(s) are unavailable for this decorator.',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Center(
                    child: ElevatedButton.icon(
                      onPressed: isLoadingAvailability ? null : pickDate,
                      icon: const Icon(Icons.calendar_today),
                      label: Text(
                        isLoadingAvailability
                            ? 'Loading availability...'
                            : selectedDate == null
                                ? 'Select Event Date'
                                : selectedDate.toString().split(' ')[0],
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : sendRequest,
                      child: isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text('Send Booking Request'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
