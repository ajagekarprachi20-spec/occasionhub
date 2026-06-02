import 'package:flutter/material.dart';

class PersonalServicePackage {
  final String id;
  final String title;
  final String price;
  final String description;
  final String duration;
  final List<String> includes;

  const PersonalServicePackage({
    required this.id,
    required this.title,
    required this.price,
    required this.description,
    required this.duration,
    required this.includes,
  });

  PersonalServicePackage copyWith({
    String? id,
    String? title,
    String? price,
    String? description,
    String? duration,
    List<String>? includes,
  }) {
    return PersonalServicePackage(
      id: id ?? this.id,
      title: title ?? this.title,
      price: price ?? this.price,
      description: description ?? this.description,
      duration: duration ?? this.duration,
      includes: includes ?? this.includes,
    );
  }
}

class PersonalServicePost {
  final String title;
  final String caption;

  const PersonalServicePost({
    required this.title,
    required this.caption,
  });
}

class PersonalServiceBooking {
  final String id;
  final String personName;
  final String packageTitle;
  final String eventDate;
  final String status;

  const PersonalServiceBooking({
    required this.id,
    required this.personName,
    required this.packageTitle,
    required this.eventDate,
    required this.status,
  });

  PersonalServiceBooking copyWith({
    String? id,
    String? personName,
    String? packageTitle,
    String? eventDate,
    String? status,
  }) {
    return PersonalServiceBooking(
      id: id ?? this.id,
      personName: personName ?? this.personName,
      packageTitle: packageTitle ?? this.packageTitle,
      eventDate: eventDate ?? this.eventDate,
      status: status ?? this.status,
    );
  }
}

class PersonalServiceContent {
  static int _bookingCounter = 100;
  static int _packageCounter = 100;
  static final ValueNotifier<int> changeCounter = ValueNotifier<int>(0);

  static final Map<String, List<PersonalServicePackage>> _packageStore = {};
  static final Map<String, List<PersonalServicePost>> _postStore = {};
  static final Map<String, List<PersonalServiceBooking>> _vendorBookingStore = {};
  static final Map<String, List<PersonalServiceBooking>> _userBookingStore = {};

  static List<PersonalServicePackage> packages(String key) {
    return List<PersonalServicePackage>.unmodifiable(
      _packageStore.putIfAbsent(key, () => List.of(_defaultPackages(key))),
    );
  }

  static List<PersonalServicePost> posts(String key) {
    return List<PersonalServicePost>.unmodifiable(
      _postStore.putIfAbsent(key, () => List.of(_defaultPosts(key))),
    );
  }

  static List<PersonalServiceBooking> bookings(String key, bool isVendor) {
    final store = isVendor ? _vendorBookingStore : _userBookingStore;
    return List<PersonalServiceBooking>.unmodifiable(
      store.putIfAbsent(key, () => List.of(_defaultBookings(key, isVendor))),
    );
  }

  static void addPackage(String key, PersonalServicePackage package) {
    _packageStore.putIfAbsent(key, () => List.of(_defaultPackages(key)));
    _packageStore[key]!.insert(
      0,
      package.copyWith(id: 'package_${_packageCounter++}'),
    );
    changeCounter.value++;
  }

  static void updatePackage({
    required String key,
    required String packageId,
    required PersonalServicePackage updatedPackage,
  }) {
    _packageStore.putIfAbsent(key, () => List.of(_defaultPackages(key)));
    _packageStore[key] = _packageStore[key]!
        .map(
          (package) => package.id == packageId
              ? updatedPackage.copyWith(id: packageId)
              : package,
        )
        .toList();
    changeCounter.value++;
  }

  static void addPost(String key, PersonalServicePost post) {
    _postStore.putIfAbsent(key, () => List.of(_defaultPosts(key)));
    _postStore[key]!.insert(0, post);
    changeCounter.value++;
  }

  static void addBooking({
    required String key,
    required String customerName,
    required String packageTitle,
    required String eventDate,
  }) {
    final id = 'booking_${_bookingCounter++}';
    final booking = PersonalServiceBooking(
      id: id,
      personName: customerName,
      packageTitle: packageTitle,
      eventDate: eventDate,
      status: 'pending',
    );

    _vendorBookingStore.putIfAbsent(key, () => List.of(_defaultBookings(key, true)));
    _userBookingStore.putIfAbsent(key, () => List.of(_defaultBookings(key, false)));

    _vendorBookingStore[key]!.insert(0, booking);
    _userBookingStore[key]!.insert(
      0,
      booking.copyWith(personName: 'You'),
    );
    changeCounter.value++;
  }

  static void updateBookingStatus({
    required String key,
    required String bookingId,
    required String status,
  }) {
    _vendorBookingStore.putIfAbsent(key, () => List.of(_defaultBookings(key, true)));
    _userBookingStore.putIfAbsent(key, () => List.of(_defaultBookings(key, false)));

    _vendorBookingStore[key] = _vendorBookingStore[key]!
        .map(
          (booking) => booking.id == bookingId
              ? booking.copyWith(status: status)
              : booking,
        )
        .toList();

    _userBookingStore[key] = _userBookingStore[key]!
        .map(
          (booking) => booking.id == bookingId
              ? booking.copyWith(status: status)
              : booking,
        )
        .toList();
    changeCounter.value++;
  }

  static List<PersonalServicePackage> _defaultPackages(String key) {
    switch (key) {
      case 'makeup':
        return const [
          PersonalServicePackage(
            id: 'makeup_package_1',
            title: 'Bridal Glow Package',
            price: '12,999',
            description: 'HD bridal makeup with hairstyle and draping support.',
            duration: '5 hours',
            includes: ['HD makeup', 'Hair styling', 'Draping support'],
          ),
          PersonalServicePackage(
            id: 'makeup_package_2',
            title: 'Engagement Look',
            price: '7,499',
            description: 'Soft glam makeup for engagement and reception events.',
            duration: '3 hours',
            includes: ['Party makeup', 'Lashes', 'Touch-up kit'],
          ),
          PersonalServicePackage(
            id: 'makeup_package_3',
            title: 'Family Event Makeup',
            price: '4,999',
            description: 'Elegant makeup for close family members.',
            duration: '2 hours',
            includes: ['Base makeup', 'Hairstyle', 'Light contour'],
          ),
        ];
      case 'mehendi':
        return const [
          PersonalServicePackage(
            id: 'mehendi_package_1',
            title: 'Bridal Mehendi Premium',
            price: '9,999',
            description: 'Detailed bridal mehendi for hands and feet.',
            duration: '6 hours',
            includes: ['Bridal design', 'Feet mehendi', 'Aftercare guidance'],
          ),
          PersonalServicePackage(
            id: 'mehendi_package_2',
            title: 'Guest Mehendi Group',
            price: '5,499',
            description: 'Guest mehendi service for small family functions.',
            duration: '4 hours',
            includes: ['Up to 20 guests', 'Simple patterns', 'Fast coverage'],
          ),
          PersonalServicePackage(
            id: 'mehendi_package_3',
            title: 'Festival Mehendi',
            price: '2,499',
            description: 'Stylish Arabic and modern mehendi patterns.',
            duration: '90 min',
            includes: ['Arabic style', 'Floral design', 'Custom patterns'],
          ),
        ];
      default:
        return const [
          PersonalServicePackage(
            id: 'dj_package_1',
            title: 'Wedding DJ Night',
            price: '18,999',
            description: 'Complete DJ setup for sangeet and reception events.',
            duration: '6 hours',
            includes: ['DJ console', 'Basic lights', 'Sound setup'],
          ),
          PersonalServicePackage(
            id: 'dj_package_2',
            title: 'Live Dhol & DJ Combo',
            price: '14,499',
            description: 'High-energy combo performance for entries.',
            duration: '4 hours',
            includes: ['DJ set', 'Dhol performers', 'Entry soundtrack'],
          ),
          PersonalServicePackage(
            id: 'dj_package_3',
            title: 'Cocktail Event Music',
            price: '10,999',
            description: 'Curated music set for engagement evenings.',
            duration: '3 hours',
            includes: ['Curated playlist', 'MC support', 'Dance floor vibe'],
          ),
        ];
    }
  }

  static List<PersonalServicePost> _defaultPosts(String key) {
    switch (key) {
      case 'makeup':
        return const [
          PersonalServicePost(
            title: 'Bridal Portfolio',
            caption: 'Signature bridal looks with soft glam styling.',
          ),
          PersonalServicePost(
            title: 'Reception Highlights',
            caption: 'Modern reception-ready makeup and hairstyle combinations.',
          ),
        ];
      case 'mehendi':
        return const [
          PersonalServicePost(
            title: 'Bridal Design Showcase',
            caption: 'Intricate bridal patterns with personalized motifs.',
          ),
          PersonalServicePost(
            title: 'Arabic Collection',
            caption: 'Fast and elegant Arabic mehendi styles.',
          ),
        ];
      default:
        return const [
          PersonalServicePost(
            title: 'Sangeet Crowd Energy',
            caption: 'High-energy music programming for dance performances.',
          ),
          PersonalServicePost(
            title: 'Reception Lighting Setup',
            caption: 'DJ stage ambience with sound and light coordination.',
          ),
        ];
    }
  }

  static List<PersonalServiceBooking> _defaultBookings(String key, bool isVendor) {
    if (isVendor) {
      switch (key) {
        case 'makeup':
          return const [
            PersonalServiceBooking(
              id: 'makeup_vendor_1',
              personName: 'Aarohi Sharma',
              packageTitle: 'Bridal Glow Package',
              eventDate: '12 May 2026',
              status: 'pending',
            ),
            PersonalServiceBooking(
              id: 'makeup_vendor_2',
              personName: 'Riya Patel',
              packageTitle: 'Engagement Look',
              eventDate: '18 May 2026',
              status: 'approved',
            ),
            PersonalServiceBooking(
              id: 'makeup_vendor_3',
              personName: 'Neha Verma',
              packageTitle: 'Family Event Makeup',
              eventDate: '25 May 2026',
              status: 'rejected',
            ),
          ];
        case 'mehendi':
          return const [
            PersonalServiceBooking(
              id: 'mehendi_vendor_1',
              personName: 'Ishita Jain',
              packageTitle: 'Bridal Mehendi Premium',
              eventDate: '11 May 2026',
              status: 'pending',
            ),
            PersonalServiceBooking(
              id: 'mehendi_vendor_2',
              personName: 'Sana Khan',
              packageTitle: 'Guest Mehendi Group',
              eventDate: '19 May 2026',
              status: 'approved',
            ),
            PersonalServiceBooking(
              id: 'mehendi_vendor_3',
              personName: 'Pooja Das',
              packageTitle: 'Festival Mehendi',
              eventDate: '27 May 2026',
              status: 'rejected',
            ),
          ];
        default:
          return const [
            PersonalServiceBooking(
              id: 'dj_vendor_1',
              personName: 'Rahul Mehta',
              packageTitle: 'Wedding DJ Night',
              eventDate: '14 May 2026',
              status: 'pending',
            ),
            PersonalServiceBooking(
              id: 'dj_vendor_2',
              personName: 'Karan Sethi',
              packageTitle: 'Live Dhol & DJ Combo',
              eventDate: '20 May 2026',
              status: 'approved',
            ),
            PersonalServiceBooking(
              id: 'dj_vendor_3',
              personName: 'Dev Kapoor',
              packageTitle: 'Cocktail Event Music',
              eventDate: '29 May 2026',
              status: 'rejected',
            ),
          ];
      }
    }

    switch (key) {
      case 'makeup':
        return const [
          PersonalServiceBooking(
            id: 'makeup_user_1',
            personName: 'You',
            packageTitle: 'Bridal Glow Package',
            eventDate: '12 May 2026',
            status: 'pending',
          ),
          PersonalServiceBooking(
            id: 'makeup_user_2',
            personName: 'You',
            packageTitle: 'Engagement Look',
            eventDate: '18 May 2026',
            status: 'approved',
          ),
        ];
      case 'mehendi':
        return const [
          PersonalServiceBooking(
            id: 'mehendi_user_1',
            personName: 'You',
            packageTitle: 'Bridal Mehendi Premium',
            eventDate: '11 May 2026',
            status: 'pending',
          ),
          PersonalServiceBooking(
            id: 'mehendi_user_2',
            personName: 'You',
            packageTitle: 'Festival Mehendi',
            eventDate: '26 May 2026',
            status: 'approved',
          ),
        ];
      default:
        return const [
          PersonalServiceBooking(
            id: 'dj_user_1',
            personName: 'You',
            packageTitle: 'Wedding DJ Night',
            eventDate: '16 May 2026',
            status: 'pending',
          ),
          PersonalServiceBooking(
            id: 'dj_user_2',
            personName: 'You',
            packageTitle: 'Cocktail Event Music',
            eventDate: '21 May 2026',
            status: 'approved',
          ),
        ];
    }
  }

  static Color statusColor(String status) {
    switch (status) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }
}
