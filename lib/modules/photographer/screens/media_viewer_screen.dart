import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class MediaViewerScreen extends StatefulWidget {
  final String mediaUrl;
  final String mediaType;
  final String title;

  const MediaViewerScreen({
    super.key,
    required this.mediaUrl,
    required this.mediaType,
    required this.title,
  });

  @override
  State<MediaViewerScreen> createState() => _MediaViewerScreenState();
}

class _MediaViewerScreenState extends State<MediaViewerScreen> {
  late final WebViewController _controller;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();

    final isVideo = widget.mediaType.toLowerCase() == 'video';

    if (isVideo) {
      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageFinished: (_) {
              setState(() => isLoading = false);
            },
          ),
        );

      final html = '''
      <html>
        <body style="margin:0;background:#000;display:flex;align-items:center;justify-content:center;height:100vh;">
          <video controls autoplay style="width:100%;height:100%;" src="${widget.mediaUrl}"></video>
        </body>
      </html>
      ''';

      _controller.loadHtmlString(html);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isVideo = widget.mediaType.toLowerCase() == 'video';

    /// ✅ If URL empty
    if (widget.mediaUrl.isEmpty) {
      return const Scaffold(
        body: Center(child: Text("No media found")),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: isVideo
          ? Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (isLoading)
            const Center(child: CircularProgressIndicator()),
        ],
      )
          : InteractiveViewer(
        child: Center(
          child: Image.network(
            widget.mediaUrl,
            fit: BoxFit.contain,

            /// Loading
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return const Center(
                child: CircularProgressIndicator(),
              );
            },

            /// Error
            errorBuilder: (_, __, ___) {
              return const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.broken_image, size: 60),
                  SizedBox(height: 10),
                  Text("Unable to load media"),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}