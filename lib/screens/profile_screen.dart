import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_controller.dart';
import '../services/user_profile_service.dart';
import '../widgets/occasionhub_logo.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _profileService = UserProfileService();

  bool _isLoading = true;
  bool _isSaving = false;
  String _email = '';
  String _role = 'user';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      return;
    }

    try {
      final data = await _profileService.resolveProfile(
        user,
        createIfMissing: true,
      );

      _nameController.text = (data?['name'] ?? user.displayName ?? '').toString();
      _phoneController.text = (data?['phone'] ?? '').toString();
      _addressController.text = (data?['address'] ?? '').toString();
      _email = (data?['email'] ?? user.email ?? '').toString();
      _role = (data?['role'] ?? 'user').toString();
    } catch (_) {
      _email = user.email ?? '';
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }

    setState(() => _isSaving = true);

    try {
      final profilePayload = _profileService.normalizeProfilePayload({
        'id': user.uid,
        'firebase_uid': user.uid,
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'email': _email,
        'role': _role,
        });

      await _profileService.cacheProfile(user, profilePayload);

      try {
        await Supabase.instance.client.from('users').upsert(profilePayload);
      } catch (_) {}

      await user.updateDisplayName(_nameController.text.trim());

      if (!mounted) {
        return;
      }

      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update profile: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppControllerScope.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const OccasionHubLogo(showSubtitle: true),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(labelText: 'Full name'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter your name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    initialValue: _email,
                    enabled: false,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(labelText: 'Phone'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _addressController,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Address'),
                  ),
                  const SizedBox(height: 16),
                    TextFormField(
                      initialValue: _role,
                      enabled: false,
                      decoration: const InputDecoration(labelText: 'Account type'),
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile.adaptive(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      secondary: Icon(
                        controller.isDarkMode
                            ? Icons.dark_mode_outlined
                            : Icons.light_mode_outlined,
                      ),
                      title: Text(
                        controller.isDarkMode ? 'Dark Mode' : 'Light Mode',
                      ),
                      value: controller.isDarkMode,
                      onChanged: (value) {
                        controller.toggleDarkMode(value);
                      },
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveProfile,
                      child: _isSaving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Save Changes'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
