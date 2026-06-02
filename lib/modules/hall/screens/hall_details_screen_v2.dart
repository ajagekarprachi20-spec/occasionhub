import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../widgets/booking_date_picker_dialog.dart';
import '../models/hall_model.dart';
import '../services/hall_service_v2.dart';

class HallDetailsScreenV2 extends StatefulWidget {
  const HallDetailsScreenV2({
    super.key,
    required this.hall,
  });

  final HallModel hall;

  @override
  State<HallDetailsScreenV2> createState() => _HallDetailsScreenV2State();
}

class _HallDetailsScreenV2State extends State<HallDetailsScreenV2> {
  final HallServiceV2 _service = HallServiceV2();

  DateTime? selectedDate;
  Set<DateTime> unavailableDates = {};
  bool loading = false;
  bool isLoadingAvailability = true;
  String role = 'user';

  @override
  void initState() {
    super.initState();
    _loadRole();
    _loadUnavailableDates();
  }

  Future<void> _loadRole() async {
    final fetchedRole = await _service.fetchRole();
    if (!mounted) {
      return;
    }
    setState(() => role = fetchedRole);
  }

  Future<void> _loadUnavailableDates() async {
    final dates = await _service.fetchUnavailableDates(
      hallId: widget.hall.id,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      unavailableDates = dates;
      isLoadingAvailability = false;
    });
  }

  DateTime _dateOnly(DateTime value) {
    return DateTime(value.year, value.month, value.day);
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

  Future<void> _pickDate() async {
    if (isLoadingAvailability) {
      return;
    }

    final pickedDate = await showBookingDatePickerDialog(
      context: context,
      title: 'Select Hall Event Date',
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
      unavailableDates: unavailableDates,
      initialDate: selectedDate != null && !_isUnavailableDate(selectedDate!)
          ? selectedDate
          : _firstAvailableDate(),
    );

    if (pickedDate != null && mounted) {
      setState(() => selectedDate = pickedDate);
    }
  }

  Future<void> _bookHall() async {
    if (selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select date first')),
      );
      return;
    }

    setState(() => loading = true);

    try {
      await _service.sendRequest(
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
      if (!mounted) {
        return;
      }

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
    final location = widget.hall.location.trim();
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
            child: hall.imageUrl.isEmpty
                ? Container(
                    height: 220,
                    color: Colors.grey.shade200,
                    alignment: Alignment.center,
                    child: const Icon(Icons.home_work_outlined, size: 60),
                  )
                : Image.network(
                    hall.imageUrl,
                    height: 220,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 220,
                      color: Colors.grey.shade200,
                      alignment: Alignment.center,
                      child: const Icon(Icons.broken_image_outlined, size: 60),
                    ),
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
            'Rs. ${hall.price.toStringAsFixed(0)}',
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
          if (role == 'user' && unavailableDates.isNotEmpty) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.event_busy_outlined, color: Colors.red),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${unavailableDates.length} approved date(s) are unavailable for this hall.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (role == 'user')
            ElevatedButton(
              onPressed: isLoadingAvailability ? null : _pickDate,
              child: Text(
                isLoadingAvailability
                    ? 'Loading availability...'
                    : selectedDate == null
                    ? 'Select Event Date'
                    : selectedDate!.toString().split(' ').first,
              ),
            ),
          const SizedBox(height: 16),
          if (role == 'user')
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: loading ? null : _bookHall,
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
