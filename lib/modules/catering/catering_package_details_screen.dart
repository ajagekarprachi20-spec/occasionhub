import 'package:flutter/material.dart';

import '../../widgets/booking_date_picker_dialog.dart';
import 'catering_menu_screen.dart';
import 'catering_posts_screen.dart';
import 'catering_reviews_screen.dart';
import 'catering_service_v2.dart';

class CateringPackageDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> package;

  const CateringPackageDetailsScreen({
    super.key,
    required this.package,
  });

  @override
  State<CateringPackageDetailsScreen> createState() =>
      _CateringPackageDetailsScreenState();
}

class _CateringPackageDetailsScreenState
    extends State<CateringPackageDetailsScreen> {
  final CateringServiceV2 service = CateringServiceV2();
  final TextEditingController guestCountController = TextEditingController();

  List<Map<String, dynamic>> posts = [];
  Set<DateTime> unavailableDates = {};
  DateTime? selectedDate;
  String role = 'user';
  bool isLoadingPosts = true;
  bool isSubmitting = false;

  @override
  void initState() {
    super.initState();
    guestCountController.text =
        (widget.package['people_count'] ?? '').toString();
    _loadPage();
  }

  Future<void> _loadPage() async {
    await Future.wait([
      _loadRole(),
      _loadPosts(),
      _loadUnavailableDates(),
    ]);
  }

  Future<void> _loadRole() async {
    try {
      final fetchedRole = await service.fetchRole();
      if (!mounted) {
        return;
      }
      setState(() => role = fetchedRole);
    } catch (_) {}
  }

  Future<void> _loadPosts() async {
    final fetchedPosts = await service.fetchPosts(
      vendorId: (widget.package['vendor_id'] ?? '').toString(),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      posts = fetchedPosts;
      isLoadingPosts = false;
    });
  }

  Future<void> _loadUnavailableDates() async {
    final dates = await service.fetchUnavailableDates(
      vendorId: (widget.package['vendor_id'] ?? '').toString(),
    );

    if (!mounted) {
      return;
    }

    setState(() => unavailableDates = dates);
  }

  Future<void> _book() async {
    if (selectedDate == null || guestCountController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select date and guest count')),
      );
      return;
    }

    if (_isUnavailableDate(selectedDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This date is already booked. Please choose another date.'),
        ),
      );
      return;
    }

    final guestCount = int.tryParse(guestCountController.text.trim());
    if (guestCount == null || guestCount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid guest count')),
      );
      return;
    }

    setState(() => isSubmitting = true);

    try {
      await service.createBooking(
        package: widget.package,
        date: selectedDate!,
        guestCount: guestCount,
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking request sent')),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isSubmitting = false);
      }
    }
  }

  void _openPostPreview(Map<String, dynamic> post) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              child: Image.network(
                (post['image_url'] ?? '').toString(),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 220,
                  color: Colors.grey.shade200,
                  alignment: Alignment.center,
                  child: const Icon(Icons.broken_image_outlined),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                (post['title'] ?? 'Vendor Post').toString(),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isUnavailableDate(DateTime date) {
    final selected = DateTime(date.year, date.month, date.day);
    return unavailableDates.contains(selected);
  }

  DateTime _firstAvailableDate() {
    var date = DateTime.now();
    while (_isUnavailableDate(date)) {
      date = date.add(const Duration(days: 1));
    }
    return date;
  }

  Future<void> _pickDate() async {
    final pickedDate = await showBookingDatePickerDialog(
      context: context,
      title: 'Select Catering Event Date',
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

  Widget _buildPostCard(Map<String, dynamic> post) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(16),
            ),
            onTap: () => _openPostPreview(post),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              child: Image.network(
                (post['image_url'] ?? '').toString(),
                height: 220,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 220,
                  color: Colors.grey.shade200,
                  alignment: Alignment.center,
                  child: const Icon(Icons.image_not_supported),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              (post['title'] ?? 'Vendor Post').toString(),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    guestCountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final package = widget.package;
    final imageUrl = (package['image_url'] ?? '').toString();

    return Scaffold(
      appBar: AppBar(
        title: Text((package['package_name'] ?? 'Package').toString()),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: imageUrl.isEmpty
                ? Container(
                    height: 220,
                    color: Colors.orange.shade100,
                    alignment: Alignment.center,
                    child: const Icon(Icons.restaurant_menu, size: 56),
                  )
                : Image.network(
                    imageUrl,
                    height: 220,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 220,
                      color: Colors.orange.shade100,
                      alignment: Alignment.center,
                      child: const Icon(Icons.broken_image_outlined, size: 56),
                    ),
                  ),
          ),
          const SizedBox(height: 16),
          Text(
            (package['package_name'] ?? 'Package').toString(),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text('Event: ${(package['event_type'] ?? '-').toString()}'),
          const SizedBox(height: 4),
          Text('Food: ${(package['food_type'] ?? '-').toString()}'),
          const SizedBox(height: 4),
          Text('People: ${(package['people_count'] ?? '-').toString()}'),
          const SizedBox(height: 8),
          Text(
            'Rs. ${(package['price'] ?? 0).toString()}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: Colors.green,
            ),
          ),
          const SizedBox(height: 12),
          Text((package['description'] ?? '').toString()),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CateringMenuScreen(
                        vendorId: (package['vendor_id'] ?? '').toString(),
                        title:
                            '${(package['package_name'] ?? 'Vendor').toString()} Menu',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.restaurant_menu_outlined),
                label: const Text('View Menu'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CateringReviewsScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.rate_review_outlined),
                label: const Text('Reviews'),
              ),
            ],
          ),
          if (role != 'catering') ...[
            const SizedBox(height: 16),
            TextField(
              controller: guestCountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Guest Count',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_month),
              label: Text(
                selectedDate == null
                    ? 'Select Event Date'
                    : selectedDate!.toString().split(' ').first,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isSubmitting ? null : _book,
                child: isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Send Booking Request'),
              ),
            ),
          ],
          const SizedBox(height: 24),
          if (unavailableDates.isNotEmpty) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.event_busy_outlined, color: Colors.red),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${unavailableDates.length} approved date(s) are blocked for this vendor.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          const Text(
            'Vendor Posts',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CateringPostsScreen(
                      vendorId: (package['vendor_id'] ?? '').toString(),
                      title:
                          '${(package['package_name'] ?? 'Vendor').toString()} Posts',
                    ),
                  ),
                );
              },
              child: const Text('View all posts'),
            ),
          ),
          if (isLoadingPosts)
            const Center(child: CircularProgressIndicator())
          else if (posts.isEmpty)
            const Text('No posts shared by this vendor yet.')
          else
            ...posts.take(3).map(_buildPostCard),
        ],
      ),
    );
  }
}
