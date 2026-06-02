import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_controller.dart';
import '../services/user_profile_service.dart';
import '../widgets/occasionhub_logo.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _profileService = UserProfileService();

  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _verificationSent = false;

  // ✅ NEW: ROLE VARIABLES
  String selectedRole = 'user';
  String selectedSubRole = 'hall';

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _register() async {

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {

      final userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final user = userCredential.user;

      if (user != null) {
        await user.updateDisplayName(_nameController.text.trim());

        if (!user.emailVerified) {
          await user.sendEmailVerification();
        }

        final finalRole = selectedRole == 'vendor' ? selectedSubRole : 'user';

        await _profileService.resolveProfile(
          user,
          defaultRole: finalRole,
          createIfMissing: true,
        );

        final profilePayload = _profileService.normalizeProfilePayload({
          'id': user.uid,
          'firebase_uid': user.uid,
          'name': _nameController.text.trim(),
          'email': _emailController.text.trim(),
          'phone': _phoneController.text.trim(),
          'address': _addressController.text.trim(),
          'role': finalRole,
        });

        try {
          await Supabase.instance.client.from('users').upsert(profilePayload);
        } catch (_) {}

        await FirebaseAuth.instance.signOut();
        await _profileService.clearCachedRole(user);

        if (!mounted) {
          return;
        }

        setState(() => _verificationSent = true);
        _showMessage('Verification email sent. Please verify, then login.');
      }

    } on FirebaseAuthException catch (e) {
      _showMessage(e.message ?? 'Registration failed');
    } catch (e) {
      _showMessage('Error: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ✅ ROLE SELECTION (BOTTOM SHEET — SAME STYLE AS LOGIN)
  void _selectRole() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              _roleBox("Customer", Colors.indigo, () {
                setState(() {
                  selectedRole = "user";
                });
                Navigator.pop(context);
              }),

              _roleBox("Vendor", const Color(0xFF0E5F5C), _showVendorRoles),

            ],
          ),
        );
      },
    );
  }

  void _showVendorRoles() {

    Navigator.pop(context);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              _roleBox('Hall / Venue', Colors.teal, () => _setVendor("hall")),
              _roleBox('Catering', Colors.orange, () => _setVendor("catering")),
              _roleBox('Decoration', Colors.purple, () => _setVendor("decoration")),
              _roleBox('Photography', Colors.blue, () => _setVendor("photography")),

              _roleBox(
                'Personal Services',
                Colors.green,
                _showPersonalServices,
                showArrow: true,
              ),
            ],
          ),
        );
      },
    );
  }

  void _showPersonalServices() {

    Navigator.pop(context);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              _roleBox('Makeup Artist', Colors.pink,
                      () => _setVendor("makeup")),

              _roleBox('Mehendi Artist', Colors.brown,
                      () => _setVendor("mehendi")),

              _roleBox('DJ Brand', Colors.deepPurple,
                      () => _setVendor("dj")),
            ],
          ),
        );
      },
    );
  }

  void _setVendor(String role) {
    setState(() {
      selectedRole = 'vendor';
      selectedSubRole = role;
    });
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = AppControllerScope.of(context).isDarkMode;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Register'),
        actions: [
          IconButton(
            tooltip: isDarkMode ? 'Switch to light mode' : 'Switch to dark mode',
            onPressed: () {
              AppControllerScope.of(context).toggleDarkMode(!isDarkMode);
            },
            icon: Icon(
              isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,

          child: ListView(
            children: [
              const OccasionHubLogo(showSubtitle: true),
              const SizedBox(height: 20),

              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: "Name"),
                validator: (value) =>
                value!.isEmpty ? "Enter name" : null,
              ),

              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: "Email"),
                validator: (value) =>
                value!.isEmpty ? "Enter email" : null,
              ),

              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(labelText: "Phone"),
              ),

              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(labelText: "Address"),
              ),

              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: "Password"),
                obscureText: true,
                validator: (value) =>
                value!.length < 6 ? "Minimum 6 characters" : null,
              ),

              const SizedBox(height: 20),

              // ✅ SELECT ROLE BUTTON (NO UI BREAK)
              ElevatedButton(
                onPressed: _selectRole,
                child: Text(
                  selectedRole == 'user'
                      ? 'Register as Customer'
                      : 'Register as ${selectedSubRole.toUpperCase()} Vendor',
                ),
              ),

              const SizedBox(height: 10),

              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                onPressed: _register,
                child: const Text("Register"),
              ),

              if (_verificationSent)
                const Padding(
                  padding: EdgeInsets.only(top: 20),
                  child: Text(
                    'Verification email sent. Please verify before login.',
                    style: TextStyle(color: Colors.green),
                  ),
                ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Already have an account? Login'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- UI HELPER ----------
  Widget _roleBox(
      String text,
      Color color,
      VoidCallback onTap, {
        bool showArrow = false,
      }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
              if (showArrow)
                Icon(Icons.arrow_forward_ios, size: 16, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
