import 'package:flutter/material.dart';

import 'personal_service_module_screen.dart';

class MehendiHomeScreen extends StatelessWidget {
  final bool isVendor;

  const MehendiHomeScreen({
    super.key,
    required this.isVendor,
  });

  @override
  Widget build(BuildContext context) {
    return PersonalServiceModuleScreen(
      serviceKey: 'mehendi',
      title: 'Mehendi Artist',
      color: Colors.brown,
      icon: Icons.brush,
      isVendor: isVendor,
    );
  }
}
