import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../services/user_profile_service.dart';
import '../services/decoration_service.dart';

class AddDecorationScreen extends StatefulWidget {
  const AddDecorationScreen({super.key});

  @override
  State<AddDecorationScreen> createState() => _AddDecorationScreenState();
}

class _AddDecorationScreenState extends State<AddDecorationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _profileService = UserProfileService();

  final title = TextEditingController();
  final theme = TextEditingController(); // ✅ NEW
  final price = TextEditingController();
  final description = TextEditingController();

  String type = "Indoor"; // ✅ NEW (dropdown default)

  File? selectedImage;
  bool isLoading = false;

  /// 📸 PICK IMAGE
  Future<void> pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() {
        selectedImage = File(image.path);
      });
    }
  }

  /// 💾 SAVE DECORATION
  Future<void> saveDecoration() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("User not logged in")),
      );
      return;
    }

    try {
      /// 🔥 CHECK ROLE FROM SUPABASE
      final role = await _profileService.resolveRole(
        user,
        defaultRole: 'user',
        createIfMissing: true,
      );

      /// ❌ BLOCK NON-DECORATION VENDOR
      if (role != "decoration") {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Only decoration vendors allowed")),
        );
        return;
      }

      if (selectedImage == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please select an image")),
        );
        return;
      }

      setState(() => isLoading = true);

      /// 📤 UPLOAD IMAGE
      final imageUrl =
      await DecorationService().uploadImage(selectedImage!.path);

      /// 🎉 ADD DECORATION
      await DecorationService().addDecoration(
        title: title.text.trim(),
        theme: theme.text.trim(), // ✅ NEW
        type: type, // ✅ NEW
        price: double.parse(price.text.trim()),
        description: description.text.trim(),
        imageUrl: imageUrl,
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Decoration Added 🎉")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Add Decoration"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              /// 🎨 TITLE
              TextFormField(
                controller: title,
                decoration: const InputDecoration(
                  labelText: "Decoration Title",
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value!.isEmpty ? "Enter title" : null,
              ),
              const SizedBox(height: 15),

              /// 🎭 THEME (NEW)
              TextFormField(
                controller: theme,
                decoration: const InputDecoration(
                  labelText: "Theme (e.g. Wedding, Birthday)",
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value!.isEmpty ? "Enter theme" : null,
              ),
              const SizedBox(height: 15),

              /// 🏠 TYPE DROPDOWN (NEW)
              DropdownButtonFormField<String>(
                value: type,
                items: ["Indoor", "Outdoor"]
                    .map((e) => DropdownMenuItem(
                  value: e,
                  child: Text(e),
                ))
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    type = value!;
                  });
                },
                decoration: const InputDecoration(
                  labelText: "Type",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 15),

              /// 💰 PRICE
              TextFormField(
                controller: price,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Price",
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value!.isEmpty ? "Enter price" : null,
              ),
              const SizedBox(height: 15),

              /// 📝 DESCRIPTION
              TextFormField(
                controller: description,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: "Description",
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value!.isEmpty ? "Enter description" : null,
              ),
              const SizedBox(height: 20),

              /// 🖼 IMAGE
              GestureDetector(
                onTap: pickImage,
                child: Container(
                  height: 160,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey),
                  ),
                  child: selectedImage == null
                      ? const Center(child: Text("Tap to Select Image"))
                      : ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      selectedImage!,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 25),

              /// 💾 SAVE
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: isLoading ? null : saveDecoration,
                  child: isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                    "Save Decoration",
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
