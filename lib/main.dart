import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import 'core/app_controller.dart';
import 'core/app_theme.dart';
import 'modules/catering/catering_add_menu_screen.dart';
import 'modules/catering/catering_add_package_screen.dart';
import 'modules/catering/catering_add_post.dart';
import 'modules/catering/catering_bookings_screen.dart';
import 'modules/catering/catering_home_screen.dart';
import 'modules/catering/catering_menu_screen.dart';
import 'modules/catering/catering_packages_screen.dart';
import 'modules/catering/catering_posts_screen.dart';
import 'modules/catering/catering_reviews_screen.dart';
import 'modules/decoration/screens/add_decoration_screen.dart';
import 'modules/decoration/screens/decoration_details_screen.dart';
import 'modules/decoration/screens/decoration_home_screen.dart';
import 'modules/decoration/screens/user_booking_status_screen.dart';
import 'modules/decoration/screens/vendor_decorations_screen.dart';
import 'modules/decoration/screens/vendor_requests_screen.dart' as dec;
import 'modules/hall/screens/add_hall_screen_v2.dart';
import 'modules/hall/screens/booking_requests_screen_v2.dart';
import 'modules/hall/screens/hall_home_screen.dart';
import 'modules/hall/screens/hall_list_screen_v2.dart';
import 'modules/mehendi/screens/booking_requests_screen.dart' as mehendi;
import 'modules/mehendi/screens/mehendi_user_screen.dart';
import 'modules/mehendi/screens/mehendi_vendor_screen.dart';
import 'modules/payment/invoice_screen.dart';
import 'modules/payment/payment_history.dart';
import 'modules/payment/payment_main.dart';
import 'modules/personal_services/screens/personal_services_home_screen.dart';
import 'modules/photographer/screens/photography_home_screen.dart';
import 'modules/photographer/screens/user/booking_history_screen.dart';
import 'modules/photographer/screens/vendor/add_photography_screen.dart';
import 'modules/photographer/screens/vendor/add_post_screen.dart';
import 'modules/photographer/screens/vendor/vendor_dashboard_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'services/user_profile_service.dart';

final AppController _appController = AppController();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp();
  }

  try {
    Supabase.instance.client;
  } catch (_) {
    await Supabase.initialize(
      url: 'https://yoznzqnzsilkpbdqufae.supabase.co',
      anonKey:
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Inlvem56cW56c2lsa3BiZHF1ZmFlIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Njg2NTU3NzMsImV4cCI6MjA4NDIzMTc3M30.t-y2j_xKms4SH-snIrooYHRv3bhYlac6oP6jcpjllpU',
    );
  }

  await _appController.initialize();
  runApp(MyApp(controller: _appController));
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.controller,
  });

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AppControllerScope(
      controller: controller,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          return MaterialApp(
            title: 'OccasionHub',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: controller.themeMode,
            home: const AuthGate(),
            routes: {
              '/login': (_) => const LoginScreen(),
              '/register': (_) => const RegisterScreen(),
              '/home': (_) => const HomeScreen(),
              '/hall': (_) => const HallHomeScreen(),
              '/hall_list': (_) => const HallListScreenV2(),
              '/add_hall': (_) => const AddHallScreenV2(),
              '/hall_requests': (_) => const BookingRequestsScreenV2(),
              '/decorations_user': (_) => const DecorationHomeScreen(role: 'user'),
              '/decorations_vendor': (_) => const DecorationHomeScreen(role: 'decoration'),
              '/decoration_details': (context) {
                final data = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
                return DecorationDetailsScreen(decoration: data);
              },
              '/vendor_requests': (_) => dec.VendorRequestsScreen(),
              '/vendor_decorations': (_) => const VendorDecorationsScreen(),
              '/add_decoration': (_) => const AddDecorationScreen(),
              '/vendor_decoration_requests': (_) => const dec.VendorRequestsScreen(),
              '/user_decoration_bookings': (_) => const UserBookingStatusScreen(),
              '/personal_services': (_) => const PersonalServicesHomeScreen(),
              '/mehendi_requests': (_) => mehendi.BookingRequestsScreen(),
              '/mehendi_user': (_) => const MehendiUserScreen(),
              '/mehendi_vendor': (_) => const MehendiVendorScreen(),
              '/catering': (_) => const CateringHomeScreen(),
              '/catering_menu': (_) => const CateringMenuScreen(),
              '/catering_add_menu': (_) => const CateringAddMenuScreen(),
              '/catering_packages': (_) => const CateringPackagesScreen(),
              '/catering_posts': (_) => const CateringPostsScreen(),
              '/catering_bookings': (_) => const CateringBookingsScreen(),
              '/catering_reviews': (_) => const CateringReviewsScreen(),
              '/catering_add_package': (_) => const CateringAddPackageScreen(),
              '/catering_add_post': (_) => const CateringAddPost(),
              '/photography': (_) => const PhotographyHomeScreen(),
              '/booking': (_) => const BookingHistoryScreen(),
              '/vendor_dashboard': (_) => const VendorDashboardScreen(),
              '/add_photography': (_) => const AddPhotographyScreen(),
              '/add_post': (_) => const AddPostScreen(),
              '/payment': (_) => const PaymentMain(),
              '/payment_history': (_) => const PaymentHistory(),
              '/invoice': (_) => const InvoiceScreen(),
            },
          );
        },
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  bool _requiresEmailVerification(User user) {
    final providerIds = user.providerData.map((provider) => provider.providerId);
    final usesPasswordAuth =
        providerIds.contains('password') || providerIds.isEmpty;
    return usesPasswordAuth && !user.emailVerified;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.data != null) {
          final user = snapshot.data!;
          if (_requiresEmailVerification(user)) {
            Future.microtask(() async {
              await UserProfileService().clearCachedRole(user);
              await FirebaseAuth.instance.signOut();
            });
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return const HomeScreen();
        }

        return const LoginScreen();
      },
    );
  }
}
