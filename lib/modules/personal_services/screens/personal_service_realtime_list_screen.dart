import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../widgets/booking_date_picker_dialog.dart';
import '../../photographer/models/photography_model.dart';
import '../../photographer/models/post_model.dart';
import '../../photographer/screens/media_viewer_screen.dart';
import '../../photographer/widgets/photography_package_card.dart';
import '../../photographer/widgets/photography_post_card.dart';
import '../services/personal_service_realtime_service.dart';
import 'personal_service_posts_screen.dart';

class PersonalServiceRealtimeListScreen extends StatefulWidget {
  final String serviceKey;
  final String title;
  final bool isVendor;

  const PersonalServiceRealtimeListScreen({
    super.key,
    required this.serviceKey,
    required this.title,
    required this.isVendor,
  });

  @override
  State<PersonalServiceRealtimeListScreen> createState() =>
      _PersonalServiceRealtimeListScreenState();
}

class _PersonalServiceRealtimeListScreenState
    extends State<PersonalServiceRealtimeListScreen> {
  late final PersonalServiceRealtimeService service;
  late Future<List<PhotographyModel>> packagesFuture;

  @override
  void initState() {
    super.initState();
    service = PersonalServiceRealtimeService(widget.serviceKey);
    packagesFuture = service.fetchPackages();
  }

  Future<void> _refresh() async {
    setState(() {
      packagesFuture = service.fetchPackages();
    });
    await packagesFuture;
  }

  Future<void> _openAddPackage() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _AddPersonalServicePackageScreen(
          title: widget.title,
          service: service,
        ),
      ),
    );

    if (saved == true) {
      await _refresh();
    }
  }

  Future<void> _openAddPost() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _AddPersonalServicePostScreen(
          title: widget.title,
          service: service,
        ),
      ),
    );
  }

  void _openPosts() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PersonalServicePostsScreen(
          service: service,
          title: '${widget.title} Posts',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.collections_outlined),
            onPressed: _openPosts,
          ),
          if (widget.isVendor)
            IconButton(
              icon: const Icon(Icons.add_a_photo_outlined),
              onPressed: _openAddPackage,
            ),
          if (widget.isVendor)
            IconButton(
              icon: const Icon(Icons.add_photo_alternate_outlined),
              onPressed: _openAddPost,
            ),
          if (!widget.isVendor)
            IconButton(
              icon: const Icon(Icons.book_outlined),
              onPressed: () => DefaultTabController.of(context)?.animateTo(1),
            ),
        ],
      ),
      body: FutureBuilder<List<PhotographyModel>>(
        future: packagesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Failed to load: ${snapshot.error}'));
          }

          final packages = snapshot.data ?? [];
          if (packages.isEmpty) {
            return const Center(child: Text('No packages found'));
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: packages.length,
              itemBuilder: (context, index) {
                final package = packages[index];
                return PhotographyPackageCard(
                  package: package,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _PersonalServiceDetailsScreen(
                          title: widget.title,
                          package: package,
                          service: service,
                          isVendor: widget.isVendor,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _PersonalServiceDetailsScreen extends StatefulWidget {
  final String title;
  final PhotographyModel package;
  final PersonalServiceRealtimeService service;
  final bool isVendor;

  const _PersonalServiceDetailsScreen({
    required this.title,
    required this.package,
    required this.service,
    required this.isVendor,
  });

  @override
  State<_PersonalServiceDetailsScreen> createState() =>
      _PersonalServiceDetailsScreenState();
}

class _PersonalServiceDetailsScreenState
    extends State<_PersonalServiceDetailsScreen> {
  List<PostModel> posts = [];
  DateTime? selectedDate;
  Set<DateTime> unavailableDates = {};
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
      _loadPosts(),
      _loadUnavailableDates(),
    ]);
  }

  Future<void> _loadPosts() async {
    final fetchedPosts =
        await widget.service.fetchPosts(vendorId: widget.package.vendorId);

    if (!mounted) {
      return;
    }

    setState(() {
      posts = fetchedPosts;
      isLoadingPosts = false;
    });
  }

  Future<void> _loadUnavailableDates() async {
    final dates = await widget.service.fetchUnavailableDates(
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
      title: 'Select ${widget.title} Event Date',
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
      await widget.service.sendBookingRequest(
        packageId: widget.package.id,
        vendorId: widget.package.vendorId,
        date: selectedDate!,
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

  Future<void> _toggleLike(PostModel post) async {
    try {
      await widget.service.toggleLike(post.id, isLiked: post.isLiked);
      await _loadPosts();
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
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
          if (package.type.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(package.type),
          ],
          const SizedBox(height: 6),
          Text(
            'Rs. ${package.price.toStringAsFixed(0)}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.teal,
            ),
          ),
          const SizedBox(height: 12),
          Text(package.description),
          const SizedBox(height: 20),
          if (!widget.isVendor) ...[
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
                          '${unavailableDates.length} approved date(s) are unavailable for this vendor.',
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
                    builder: (_) => PersonalServicePostsScreen(
                      service: widget.service,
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

class _AddPersonalServicePackageScreen extends StatefulWidget {
  final String title;
  final PersonalServiceRealtimeService service;

  const _AddPersonalServicePackageScreen({
    required this.title,
    required this.service,
  });

  @override
  State<_AddPersonalServicePackageScreen> createState() =>
      _AddPersonalServicePackageScreenState();
}

class _AddPersonalServicePackageScreenState
    extends State<_AddPersonalServicePackageScreen> {
  final _formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final typeController = TextEditingController();
  final priceController = TextEditingController();
  final descriptionController = TextEditingController();
  File? selectedImage;
  bool isLoading = false;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) {
      return;
    }

    setState(() {
      selectedImage = File(image.path);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a cover image')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final imageUrl =
          await widget.service.uploadPackageImage(selectedImage!.path);

      await widget.service.addPackage(
        title: titleController.text.trim(),
        type: typeController.text.trim(),
        price: double.parse(priceController.text.trim()),
        description: descriptionController.text.trim(),
        imageUrl: imageUrl,
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Package added')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Add ${widget.title} Package')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Package Title',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Enter title' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: typeController,
                decoration: const InputDecoration(
                  labelText: 'Type',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Price',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Enter price' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: descriptionController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Enter description'
                    : null,
              ),
              const SizedBox(height: 18),
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade400),
                  ),
                  child: selectedImage == null
                      ? const Center(child: Text('Tap to select cover image'))
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(selectedImage!, fit: BoxFit.cover),
                        ),
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isLoading ? null : _save,
                  child: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save Package'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddPersonalServicePostScreen extends StatefulWidget {
  final String title;
  final PersonalServiceRealtimeService service;

  const _AddPersonalServicePostScreen({
    required this.title,
    required this.service,
  });

  @override
  State<_AddPersonalServicePostScreen> createState() =>
      _AddPersonalServicePostScreenState();
}

class _AddPersonalServicePostScreenState
    extends State<_AddPersonalServicePostScreen> {
  final captionController = TextEditingController();
  File? selectedMedia;
  String mediaType = 'image';
  bool isUploading = false;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null) {
      return;
    }

    setState(() {
      selectedMedia = File(file.path);
      mediaType = 'image';
    });
  }

  Future<void> _pickVideo() async {
    final picker = ImagePicker();
    final file = await picker.pickVideo(source: ImageSource.gallery);
    if (file == null) {
      return;
    }

    setState(() {
      selectedMedia = File(file.path);
      mediaType = 'video';
    });
  }

  Future<void> _upload() async {
    if (selectedMedia == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select an image or video first')),
      );
      return;
    }

    setState(() => isUploading = true);

    try {
      final mediaUrl = await widget.service.uploadPostMedia(selectedMedia!.path);
      await widget.service.addPost(
        url: mediaUrl,
        type: mediaType,
        caption: captionController.text.trim(),
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post uploaded successfully')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isUploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasSelection = selectedMedia != null;

    return Scaffold(
      appBar: AppBar(title: Text('Add ${widget.title} Post')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.image_outlined),
                    label: const Text('Pick Image'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickVideo,
                    icon: const Icon(Icons.video_library_outlined),
                    label: const Text('Pick Video'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              height: 220,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade400),
              ),
              child: !hasSelection
                  ? const Center(child: Text('Preview will appear here'))
                  : mediaType == 'image'
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(selectedMedia!, fit: BoxFit.cover),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.play_circle_fill_rounded, size: 60),
                            SizedBox(height: 8),
                            Text('Video selected'),
                          ],
                        ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: captionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Caption',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isUploading ? null : _upload,
                child: isUploading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Upload Post'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
