import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../services/user_profile_service.dart';
import '../../../widgets/booking_date_picker_dialog.dart';
import '../models/photography_model.dart';
import '../models/post_model.dart';
import '../services/photography_service.dart';
import '../widgets/photography_post_card.dart';
import 'media_viewer_screen.dart';
import 'photography_posts_screen.dart';

class PhotographyDetailsScreen extends StatefulWidget {
  final PhotographyModel package;

  const PhotographyDetailsScreen({
    super.key,
    required this.package,
  });

  @override
  State<PhotographyDetailsScreen> createState() =>
      _PhotographyDetailsScreenState();
}

class _PhotographyDetailsScreenState extends State<PhotographyDetailsScreen> {
  final PhotographyService service = PhotographyService();
  final UserProfileService _profileService = UserProfileService();
  List<PostModel> posts = [];
  DateTime? selectedDate;
  Set<DateTime> unavailableDates = {};
  String role = 'user';
  bool isLoadingPosts = true;
  bool isSubmitting = false;
  bool isLoadingAvailability = true;

  @override
  void initState() {
    super.initState();
    _loadPage();
  }

  Future<void> _loadPage() async {
    await Future.wait([
      _getRole(),
      _loadPosts(),
      _loadUnavailableDates(),
    ]);
  }

  Future<void> _getRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }

    final fetchedRole = await _profileService.resolveRole(
      user,
      defaultRole: 'user',
      createIfMissing: true,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      role = _profileService.normalizeRoleValue(fetchedRole);
    });
  }

  Future<void> _loadPosts() async {
    final fetchedPosts =
        await service.fetchPosts(vendorId: widget.package.vendorId);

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
      vendorId: widget.package.vendorId,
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
      title: 'Select Photography Event Date',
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

  Future<void> _bookPackage() async {
    if (selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select event date first')),
      );
      return;
    }

    setState(() => isSubmitting = true);

    try {
      await service.sendBookingRequest(
        photographyId: widget.package.id,
        vendorId: widget.package.vendorId,
        date: selectedDate!,
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photography request sent')),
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

  Future<void> _toggleLike(PostModel post) async {
    await service.toggleLike(post.id, isLiked: post.isLiked);
    await _loadPosts();
  }

  void _openMedia(PostModel post) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MediaViewerScreen(
          mediaUrl: post.mediaUrl,
          mediaType: post.mediaType,
          title: post.caption.isEmpty ? 'Vendor Post' : post.caption,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final package = widget.package;

    return Scaffold(
      appBar: AppBar(title: Text(package.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              package.imageUrl,
              height: 220,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 220,
                color: Colors.grey.shade200,
                child: const Icon(Icons.broken_image_outlined, size: 48),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            package.title,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(package.type),
          const SizedBox(height: 6),
          Text(
            '₹${package.price.toStringAsFixed(0)}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.teal,
            ),
          ),
          const SizedBox(height: 12),
          Text(package.description),
          const SizedBox(height: 20),
          if (role == 'user') ...[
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
                          '${unavailableDates.length} approved date(s) are unavailable for this photographer.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            ElevatedButton.icon(
              onPressed: isLoadingAvailability ? null : _pickDate,
              icon: const Icon(Icons.calendar_month),
              label: Text(
                isLoadingAvailability
                    ? 'Loading availability...'
                    : selectedDate == null
                    ? 'Select Event Date'
                    : selectedDate!.toString().split(' ').first,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isSubmitting ? null : _bookPackage,
                child: isSubmitting
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Send Booking Request'),
              ),
            ),
            const SizedBox(height: 24),
          ],
          const Text(
            'Vendor Posts',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PhotographyPostsScreen(
                      vendorId: package.vendorId,
                      title: '${package.title} Posts',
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
            ...posts.map(
              (post) => PhotographyPostCard(
                post: post,
                onToggleLike: () => _toggleLike(post),
                onOpenMedia: () => _openMedia(post),
              ),
            ),
        ],
      ),
    );
  }
}
