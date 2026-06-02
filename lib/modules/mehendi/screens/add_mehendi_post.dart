import 'package:flutter/material.dart';
import '../services/mehendi_service.dart';

class AddMehendiPost extends StatefulWidget {
  const AddMehendiPost({super.key});

  @override
  State<AddMehendiPost> createState() => _AddMehendiPostState();
}

class _AddMehendiPostState extends State<AddMehendiPost> {
  final service = MehendiService();

  final captionController = TextEditingController();

  bool loading = false;

  Future<void> uploadPost() async {
    if (captionController.text.isEmpty) return;

    setState(() => loading = true);

    await service.addPost(
      url: "https://via.placeholder.com/300", // temp image
      mediaType: "image",
      caption: captionController.text,
    );

    setState(() => loading = false);

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Add Vendor Post")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [

            // Buttons like your UI
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.image),
                  label: const Text("Pick Image"),
                ),
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.video_call),
                  label: const Text("Pick Video"),
                ),
              ],
            ),

            const SizedBox(height: 20),

            Container(
              height: 150,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text("Preview will appear here"),
            ),

            const SizedBox(height: 20),

            TextField(
              controller: captionController,
              decoration: const InputDecoration(
                labelText: "Caption",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: loading ? null : uploadPost,
                child: loading
                    ? const CircularProgressIndicator()
                    : const Text("Upload Post"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}