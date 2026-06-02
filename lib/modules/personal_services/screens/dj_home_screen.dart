import 'package:flutter/material.dart';

import 'personal_service_module_screen.dart';

class DjHomeScreen extends StatelessWidget {
  final bool isVendor;

  const DjHomeScreen({
    super.key,
    required this.isVendor,
  });

  @override
  Widget build(BuildContext context) {
    return PersonalServiceModuleScreen(
      serviceKey: 'dj',
      title: 'DJ Band',
      color: Colors.deepPurple,
      icon: Icons.music_note,
      isVendor: isVendor,
    );
  }
}
