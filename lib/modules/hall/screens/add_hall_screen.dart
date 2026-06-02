import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/hall_service.dart';

class AddHallScreen extends StatefulWidget {
  const AddHallScreen({super.key});

  @override
  State<AddHallScreen> createState() => _AddHallScreenState();
}

class _AddHallScreenState extends State<AddHallScreen> {
  final _formKey = GlobalKey<FormState>();

  final name = TextEditingController();
  final location = TextEditingController();
  final capacity = TextEditingController();
  final price = TextEditingController();
  final description = TextEditingController();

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

  /// 💾 SAVE HALL (ROLE BASED)
  Future<void> saveHall() async {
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
      final data = await Supabase.instance.client
          .from('users')
          .select('role')
          .eq('id', user.uid)
          .single();

      /// ❌ BLOCK USER
      if (data['role'] != "hall") {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Only vendors can add halls")),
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
      await HallService().uploadImage(selectedImage!.path);

      /// 🏢 ADD HALL
      await HallService().addHall(
        name: name.text.trim(),
        description: description.text.trim(),
        location: location.text.trim(),
        capacity: int.parse(capacity.text.trim()),
        price: double.parse(price.text.trim()),
        imageUrl: imageUrl,
      );

      if (mounted) {
        Navigator.pop(context);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Hall Added Successfully 🎉")),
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
        title: const Text("Add Hall"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [

              /// 🏢 HALL NAME
              TextFormField(
                controller: name,
                decoration: const InputDecoration(
                  labelText: "Hall Name",
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value!.isEmpty ? "Enter hall name" : null,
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

              const SizedBox(height: 15),

              /// 📍 LOCATION
              TextFormField(
                controller: location,
                decoration: const InputDecoration(
                  labelText: "Location",
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value!.isEmpty ? "Enter location" : null,
              ),

              const SizedBox(height: 15),

              /// 👥 CAPACITY
              TextFormField(
                controller: capacity,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Capacity",
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value!.isEmpty ? "Enter capacity" : null,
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

              const SizedBox(height: 20),

              /// 🖼 IMAGE PICKER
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
                      ? const Center(
                    child: Text("Tap to Select Image"),
                  )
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

              /// 💾 SAVE BUTTON
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: isLoading ? null : saveHall,
                  child: isLoading
                      ? const CircularProgressIndicator(
                    color: Colors.white,
                  )
                      : const Text(
                    "Save Hall",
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