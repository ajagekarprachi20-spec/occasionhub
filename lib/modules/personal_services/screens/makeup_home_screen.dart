import 'package:flutter/material.dart';

import 'personal_service_module_screen.dart';

class MakeupHomeScreen extends StatelessWidget {
  final bool isVendor;

  const MakeupHomeScreen({
    super.key,
    required this.isVendor,
  });

  @override
  Widget build(BuildContext context) {
    return PersonalServiceModuleScreen(
      serviceKey: 'makeup',
      title: 'Makeup Artist',
      color: Colors.pink,
      icon: Icons.face_retouching_natural,
      isVendor: isVendor,
    );
  }
}
