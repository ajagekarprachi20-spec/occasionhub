import 'package:flutter/material.dart';

import '../../photographer/models/post_model.dart';
import '../../photographer/screens/media_viewer_screen.dart';
import '../../photographer/widgets/photography_post_card.dart';
import '../services/personal_service_realtime_service.dart';

class PersonalServicePostsScreen extends StatefulWidget {
  final PersonalServiceRealtimeService service;
  final String title;
  final String? vendorId;

  const PersonalServicePostsScreen({
    super.key,
    required this.service,
    required this.title,
    this.vendorId,
  });

  @override
  State<PersonalServicePostsScreen> createState() =>
      _PersonalServicePostsScreenState();
}

class _PersonalServicePostsScreenState extends State<PersonalServicePostsScreen> {
  List<PostModel> posts = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final fetchedPosts = await widget.service.fetchPosts(vendorId: widget.vendorId);

    if (!mounted) {
      return;
    }

    setState(() {
      posts = fetchedPosts;
      isLoading = false;
    });
  }

  Future<void> _toggleLike(PostModel post) async {
    try {
      await widget.service.toggleLike(post.id, isLiked: post.isLiked);
      await _load();
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  void _open(PostModel post) {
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
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : posts.isEmpty
              ? const Center(child: Text('No posts available'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: posts.length,
                    itemBuilder: (context, index) {
                      final post = posts[index];
                      return PhotographyPostCard(
                        post: post,
                        onToggleLike: () => _toggleLike(post),
                        onOpenMedia: () => _open(post),
                      );
                    },
                  ),
                ),
    );
  }
}
