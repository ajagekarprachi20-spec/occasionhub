import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'catering_service_v2.dart';

class CateringAddPackageScreen extends StatefulWidget {
  const CateringAddPackageScreen({super.key});

  @override
  State<CateringAddPackageScreen> createState() =>
      _CateringAddPackageScreenState();
}

class _CateringAddPackageScreenState extends State<CateringAddPackageScreen> {
  final _formKey = GlobalKey<FormState>();
  final CateringServiceV2 service = CateringServiceV2();
  final nameController = TextEditingController();
  final peopleController = TextEditingController();
  final priceController = TextEditingController();
  final descriptionController = TextEditingController();

  String eventType = 'Wedding';
  String foodType = 'Veg';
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

    final peopleCount = int.tryParse(peopleController.text.trim());
    final price = double.tryParse(priceController.text.trim());
    if (peopleCount == null || price == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid people count and price')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      String? imageUrl;
      if (selectedImage != null) {
        try {
          imageUrl = await service.uploadMedia(selectedImage!.path);
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Image upload failed, so the package will be saved without a cover image.',
                ),
              ),
            );
          }
        }
      }

      await service.addPackage(
        name: nameController.text.trim(),
        eventType: eventType,
        foodType: foodType,
        peopleCount: peopleCount,
        price: price,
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
  void dispose() {
    nameController.dispose();
    peopleController.dispose();
    priceController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Catering Package')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Package Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Enter package name' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: eventType,
                decoration: const InputDecoration(
                  labelText: 'Event Type',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'Wedding', child: Text('Wedding')),
                  DropdownMenuItem(value: 'Birthday', child: Text('Birthday')),
                  DropdownMenuItem(value: 'Corporate', child: Text('Corporate')),
                  DropdownMenuItem(value: 'Engagement', child: Text('Engagement')),
                ],
                onChanged: (value) => setState(() => eventType = value!),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: foodType,
                decoration: const InputDecoration(
                  labelText: 'Food Type',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'Veg', child: Text('Veg')),
                  DropdownMenuItem(value: 'Non-Veg', child: Text('Non-Veg')),
                  DropdownMenuItem(value: 'Both', child: Text('Veg & Non-Veg')),
                ],
                onChanged: (value) => setState(() => foodType = value!),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: peopleController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'People Count',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Enter people count' : null,
              ),
              const SizedBox(height: 12),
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
              const SizedBox(height: 12),
              TextFormField(
                controller: descriptionController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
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
                      ? const Center(
                          child: Text('Tap to select cover image (optional)'),
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(selectedImage!, fit: BoxFit.cover),
                        ),
                ),
              ),
              const SizedBox(height: 20),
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
