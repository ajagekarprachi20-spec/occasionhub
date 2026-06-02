import 'package:flutter/material.dart';
import 'widgets/catering_feature_card.dart';
import 'widgets/catering_section_title.dart';

class CateringMain extends StatelessWidget {
  const CateringMain({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catering'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🔹 Banner Image
            ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              child: Image.asset(
                'assets/images/catering_banner.jpeg',
                height: 220,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),

            const Padding(
              padding: EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Royal Catering Services",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 6),
                  Text("⭐ 4.8 Rating • 200+ Events Served"),
                  SizedBox(height: 6),
                  Text(
                    "Pure Veg & Non-Veg | Weddings • Birthdays • Corporate",
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),

            const CateringSectionTitle(title: "Explore"),

            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.9,
              children: const [
                CateringFeatureCard(
                  title: "Menu",
                  route: '/catering_menu',
                  image: 'assets/images/menu.jpeg',
                ),
                CateringFeatureCard(
                  title: "Packages",
                  route: '/catering_packages',
                  image: 'assets/images/packages.jpeg',
                ),
                CateringFeatureCard(
                  title: "Gallery",
                  route: '/catering_posts',
                  image: 'assets/images/gallery.jpeg',
                ),
                CateringFeatureCard(
                  title: "Reviews",
                  route: '/catering_reviews',
                  image: 'assets/images/reviews.jpeg',
                ),
              ],
            ),
          ],
        ),
      ),

      // 🔹 Bottom booking CTA
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.event_available),
              label: const Text(
                "Book Catering",
                style: TextStyle(fontSize: 16),
              ),
              onPressed: () =>
                  Navigator.pushNamed(context, '/catering_bookings'),
            ),
          ),
        ),
      ),
    );
  }
}
