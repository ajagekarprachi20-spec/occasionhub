import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../core/app_controller.dart';
import '../core/app_theme.dart';
import '../services/user_profile_service.dart';
import '../widgets/occasionhub_logo.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _profileService = UserProfileService();

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _redirectIfAlreadyLoggedIn();
    });
  }

  void _redirectIfAlreadyLoggedIn() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }

    if (user.emailVerified || user.providerData.any((p) => p.providerId != 'password')) {
      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
    }
  }

  String _roleLabel(String role) {
    switch (_profileService.normalizeRoleValue(role)) {
      case 'hall':
        return 'Hall / Venue';
      case 'catering':
        return 'Catering';
      case 'decoration':
        return 'Decoration';
      case 'photography':
        return 'Photography';
      case 'makeup':
        return 'Makeup Artist';
      case 'mehendi':
        return 'Mehendi Artist';
      case 'dj':
        return 'DJ Brand';
      default:
        return 'Customer';
    }
  }

  Future<void> _loginStrict({String role = 'user'}) async {
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.trim().isEmpty) {
      _showError('Please enter email and password');
      return;
    }

    setState(() => isLoading = true);

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final user = credential.user;
      if (user == null) {
        _showError('Invalid credentials');
        return;
      }

      if (!user.emailVerified) {
        await _profileService.clearCachedRole(user);
        await FirebaseAuth.instance.signOut();
        _showError('Please verify your email before login');
        return;
      }

      final existing = await _profileService.resolveProfile(
        user,
        defaultRole: role,
        createIfMissing: false,
      );

      final requestedRole = _profileService.normalizeRoleValue(role);
      final savedRole = _profileService.normalizeRoleValue(
        existing?['role'] ?? role,
      );
      if (existing != null && savedRole != requestedRole) {
        await _profileService.clearCachedRole(user);
        await FirebaseAuth.instance.signOut();
        _showError(
          'This account is registered as ${_roleLabel(savedRole)}. Please login with that role only.',
        );
        return;
      }

      await _profileService.cacheRole(user, requestedRole);

      if (!mounted) {
        return;
      }

      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? 'Invalid credentials');
    } catch (e) {
      _showError('Something went wrong: $e');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> _forgotPassword() async {
    final emailController = TextEditingController(
      text: _emailController.text.trim(),
    );

    final shouldSend = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Forgot Password'),
          content: TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Registered email',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Send Reset Link'),
            ),
          ],
        );
      },
    );

    if (shouldSend != true) {
      emailController.dispose();
      return;
    }

    final email = emailController.text.trim();
    emailController.dispose();

    if (email.isEmpty) {
      _showError('Please enter your email');
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password reset link sent to $email')),
      );
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? 'Unable to send reset link');
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppTheme.brandAccent,
      ),
    );
  }

  void _showVendorRoles() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _roleBox('Hall / Venue', Colors.teal, () => _loginStrict(role: 'hall')),
              _roleBox('Catering', Colors.orange, () => _loginStrict(role: 'catering')),
              _roleBox('Decoration', Colors.purple, () => _loginStrict(role: 'decoration')),
              _roleBox('Photography', Colors.blue, () => _loginStrict(role: 'photography')),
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _roleBox('Makeup Artist', Colors.pink, () => _loginStrict(role: 'makeup')),
              _roleBox('Mehendi Artist', Colors.brown, () => _loginStrict(role: 'mehendi')),
              _roleBox('DJ Brand', Colors.deepPurple, () => _loginStrict(role: 'dj')),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = AppControllerScope.of(context).isDarkMode;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.scaffoldBackgroundColor,
              isDarkMode ? AppTheme.darkSurface : Colors.white,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: OccasionHubLogo(showSubtitle: true),
                            ),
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
                        const SizedBox(height: 24),
                        Text(
                          'Welcome back',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _inputField(
                          controller: _emailController,
                          hint: 'Email',
                          icon: Icons.email_outlined,
                        ),
                        const SizedBox(height: 16),
                        _inputField(
                          controller: _passwordController,
                          hint: 'Password',
                          icon: Icons.lock_outline,
                          obscure: true,
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _forgotPassword,
                            child: const Text('Forgot password?'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (isLoading)
                          const Center(child: CircularProgressIndicator())
                        else ...[
                          _mainButton(
                            text: 'Login as Customer',
                            color: Colors.indigo,
                            onTap: () => _loginStrict(role: 'user'),
                          ),
                          const SizedBox(height: 10),
                          _mainButton(
                            text: 'Login as Vendor',
                            color: AppTheme.brandPrimary,
                            onTap: _showVendorRoles,
                          ),
                        ],
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'New user? ',
                              style: theme.textTheme.bodyMedium,
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const RegisterScreen(),
                                  ),
                                );
                              },
                              child: const Text(
                                'Register here',
                                style: TextStyle(
                                  color: AppTheme.brandPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      decoration: InputDecoration(
        prefixIcon: Icon(icon),
        hintText: hint,
      ),
    );
  }

  Widget _mainButton({
    required String text,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
        ),
        onPressed: onTap,
        child: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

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
            color: color.withOpacity(0.12),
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
