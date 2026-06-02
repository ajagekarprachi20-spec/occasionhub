import 'package:flutter/material.dart';

import 'personal_service_content.dart';

class PersonalServiceListScreen extends StatefulWidget {
  final String serviceKey;
  final String title;
  final Color color;
  final IconData icon;
  final bool isVendor;

  const PersonalServiceListScreen({
    super.key,
    required this.serviceKey,
    required this.title,
    required this.color,
    required this.icon,
    required this.isVendor,
  });

  @override
  State<PersonalServiceListScreen> createState() =>
      _PersonalServiceListScreenState();
}

class _PersonalServiceListScreenState extends State<PersonalServiceListScreen> {
  late List<PersonalServicePackage> packages;

  @override
  void initState() {
    super.initState();
    packages = PersonalServiceContent.packages(widget.serviceKey);
  }

  Future<void> _refresh() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    setState(() {
      packages = PersonalServiceContent.packages(widget.serviceKey);
    });
  }

  void _openPosts() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _PersonalServicePostsScreen(
          title: widget.title,
          color: widget.color,
          icon: widget.icon,
          posts: PersonalServiceContent.posts(widget.serviceKey),
        ),
      ),
    );
  }

  Future<void> _openAddPackage() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _AddPackageScreen(
          title: widget.title,
          color: widget.color,
          serviceKey: widget.serviceKey,
        ),
      ),
    );

    if (added == true) {
      await _refresh();
    }
  }

  Future<void> _openAddPost() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _AddPostScreen(
          title: widget.title,
          color: widget.color,
          serviceKey: widget.serviceKey,
        ),
      ),
    );

    if (added == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post added successfully')),
      );
    }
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
              icon: const Icon(Icons.add_box_outlined),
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
      body: ValueListenableBuilder<int>(
        valueListenable: PersonalServiceContent.changeCounter,
        builder: (context, _, __) {
          final currentPackages =
              PersonalServiceContent.packages(widget.serviceKey);

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: currentPackages.length,
              itemBuilder: (context, index) {
                final package = currentPackages[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => _PersonalServiceDetailsScreen(
                            serviceKey: widget.serviceKey,
                            title: widget.title,
                            color: widget.color,
                            icon: widget.icon,
                            isVendor: widget.isVendor,
                            package: package,
                          ),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              color: widget.color.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              widget.icon,
                              color: widget.color,
                              size: 34,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  package.title,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  package.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      const TextStyle(color: Colors.black54),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Text(
                                      'Rs. ${package.price}',
                                      style: TextStyle(
                                        color: widget.color,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      package.duration,
                                      style: const TextStyle(
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _PersonalServicePostsScreen extends StatelessWidget {
  final String title;
  final Color color;
  final IconData icon;
  final List<PersonalServicePost> posts;

  const _PersonalServicePostsScreen({
    required this.title,
    required this.color,
    required this.icon,
    required this.posts,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('$title Posts'),
        backgroundColor: color,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: posts.length,
        itemBuilder: (context, index) {
          final post = posts[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 170,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.14),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(18),
                    ),
                  ),
                  child: Center(child: Icon(icon, size: 56, color: color)),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        post.caption,
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PersonalServiceDetailsScreen extends StatelessWidget {
  final String serviceKey;
  final String title;
  final Color color;
  final IconData icon;
  final bool isVendor;
  final PersonalServicePackage package;

  const _PersonalServiceDetailsScreen({
    required this.serviceKey,
    required this.title,
    required this.color,
    required this.icon,
    required this.isVendor,
    required this.package,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(package.title),
        backgroundColor: color,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            height: 220,
            decoration: BoxDecoration(
              color: color.withOpacity(0.14),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Center(child: Icon(icon, size: 72, color: color)),
          ),
          const SizedBox(height: 18),
          Text(
            package.title,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Rs. ${package.price}  |  ${package.duration}',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(height: 12),
          Text(package.description, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 18),
          const Text(
            'What is included',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ...package.includes.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: color, size: 20),
                  const SizedBox(width: 10),
                  Expanded(child: Text(item)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                if (isVendor) {
                  final updated = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _AddPackageScreen(
                        title: title,
                        color: color,
                        serviceKey: serviceKey,
                        initialPackage: package,
                      ),
                    ),
                  );

                  if (updated == true && context.mounted) {
                    Navigator.pop(context);
                  }
                  return;
                }

                final booked = await showDialog<bool>(
                  context: context,
                  builder: (_) => _BookingDialog(
                    color: color,
                    packageTitle: package.title,
                    serviceKey: serviceKey,
                  ),
                );

                if (booked == true && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Booking request sent for ${package.title}'),
                    ),
                  );
                }
              },
              child: Text(isVendor ? 'Manage Package' : 'Book Now'),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddPackageScreen extends StatefulWidget {
  final String title;
  final Color color;
  final String serviceKey;
  final PersonalServicePackage? initialPackage;

  const _AddPackageScreen({
    required this.title,
    required this.color,
    required this.serviceKey,
    this.initialPackage,
  });

  @override
  State<_AddPackageScreen> createState() => _AddPackageScreenState();
}

class _AddPackageScreenState extends State<_AddPackageScreen> {
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _durationController = TextEditingController();
  final _includesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final initial = widget.initialPackage;
    if (initial != null) {
      _titleController.text = initial.title;
      _priceController.text = initial.price;
      _descriptionController.text = initial.description;
      _durationController.text = initial.duration;
      _includesController.text = initial.includes.join(', ');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();
    _includesController.dispose();
    super.dispose();
  }

  void _save() {
    if (_titleController.text.trim().isEmpty ||
        _priceController.text.trim().isEmpty ||
        _descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill required fields')),
      );
      return;
    }

    final includes = _includesController.text
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();

    final package = PersonalServicePackage(
      id: widget.initialPackage?.id ?? '',
      title: _titleController.text.trim(),
      price: _priceController.text.trim(),
      description: _descriptionController.text.trim(),
      duration: _durationController.text.trim().isEmpty
          ? 'Flexible'
          : _durationController.text.trim(),
      includes: includes.isEmpty ? ['Custom service details'] : includes,
    );

    if (widget.initialPackage == null) {
      PersonalServiceContent.addPackage(widget.serviceKey, package);
    } else {
      PersonalServiceContent.updatePackage(
        key: widget.serviceKey,
        packageId: widget.initialPackage!.id,
        updatedPackage: package,
      );
    }

    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.initialPackage == null
              ? 'Add ${widget.title} Package'
              : 'Edit ${widget.title} Package',
        ),
        backgroundColor: widget.color,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _input(_titleController, 'Package title'),
          const SizedBox(height: 12),
          _input(_priceController, 'Price'),
          const SizedBox(height: 12),
          _input(_durationController, 'Duration'),
          const SizedBox(height: 12),
          _input(_descriptionController, 'Description', maxLines: 3),
          const SizedBox(height: 12),
          _input(_includesController, 'Includes (comma separated)', maxLines: 2),
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: widget.color,
                foregroundColor: Colors.white,
              ),
              onPressed: _save,
              child: Text(
                widget.initialPackage == null
                    ? 'Save Package'
                    : 'Update Package',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _input(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }
}

class _AddPostScreen extends StatefulWidget {
  final String title;
  final Color color;
  final String serviceKey;

  const _AddPostScreen({
    required this.title,
    required this.color,
    required this.serviceKey,
  });

  @override
  State<_AddPostScreen> createState() => _AddPostScreenState();
}

class _AddPostScreenState extends State<_AddPostScreen> {
  final _titleController = TextEditingController();
  final _captionController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _captionController.dispose();
    super.dispose();
  }

  void _save() {
    if (_titleController.text.trim().isEmpty ||
        _captionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill title and caption')),
      );
      return;
    }

    PersonalServiceContent.addPost(
      widget.serviceKey,
      PersonalServicePost(
        title: _titleController.text.trim(),
        caption: _captionController.text.trim(),
      ),
    );

    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Add ${widget.title} Post'),
        backgroundColor: widget.color,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _input(_titleController, 'Post title'),
          const SizedBox(height: 12),
          _input(_captionController, 'Caption', maxLines: 4),
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: widget.color,
                foregroundColor: Colors.white,
              ),
              onPressed: _save,
              child: const Text('Save Post'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _input(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }
}

class _BookingDialog extends StatefulWidget {
  final Color color;
  final String packageTitle;
  final String serviceKey;

  const _BookingDialog({
    required this.color,
    required this.packageTitle,
    required this.serviceKey,
  });

  @override
  State<_BookingDialog> createState() => _BookingDialogState();
}

class _BookingDialogState extends State<_BookingDialog> {
  final _nameController = TextEditingController(text: 'Customer');
  final _dateController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  void _submit() {
    final customerName = _nameController.text.trim().isEmpty
        ? 'Customer'
        : _nameController.text.trim();
    final eventDate = _dateController.text.trim().isEmpty
        ? 'Date pending'
        : _dateController.text.trim();

    PersonalServiceContent.addBooking(
      key: widget.serviceKey,
      customerName: customerName,
      packageTitle: widget.packageTitle,
      eventDate: eventDate,
    );

    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Book ${widget.packageTitle}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Your name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _dateController,
            decoration: const InputDecoration(
              labelText: 'Event date',
              hintText: 'e.g. 20 May 2026',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.color,
            foregroundColor: Colors.white,
          ),
          onPressed: _submit,
          child: const Text('Confirm'),
        ),
      ],
    );
  }
}
