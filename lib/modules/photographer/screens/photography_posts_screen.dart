import 'package:flutter/material.dart';
import '../models/post_model.dart';
import '../services/photography_service.dart';
import '../widgets/photography_post_card.dart';
import 'media_viewer_screen.dart';

class PhotographyPostsScreen extends StatefulWidget {
  final String? vendorId;
  final String title;

  const PhotographyPostsScreen({
    super.key,
    this.vendorId,
    this.title = 'Photography Posts',
  });

  @override
  State<PhotographyPostsScreen> createState() => _PhotographyPostsScreenState();
}

class _PhotographyPostsScreenState extends State<PhotographyPostsScreen> {
  final PhotographyService service = PhotographyService();
  List<PostModel> posts = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final fetchedPosts = await service.fetchPosts(vendorId: widget.vendorId);

    if (!mounted) {
      return;
    }

    setState(() {
      posts = fetchedPosts;
      isLoading = false;
    });
  }

  Future<void> _toggleLike(PostModel post) async {
    await service.toggleLike(post.id, isLiked: post.isLiked);
    await _load();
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
