import 'package:flutter/material.dart';

import 'catering_add_menu_screen.dart';
import 'catering_service_v2.dart';
import 'widgets/catering_ui.dart';

class CateringMenuScreen extends StatefulWidget {
  final String? vendorId;
  final String title;

  const CateringMenuScreen({
    super.key,
    this.vendorId,
    this.title = 'Catering Menu',
  });

  @override
  State<CateringMenuScreen> createState() => _CateringMenuScreenState();
}

class _CateringMenuScreenState extends State<CateringMenuScreen> {
  final CateringServiceV2 service = CateringServiceV2();
  String role = 'user';
  String filterType = 'all';

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    String fetchedRole = 'user';
    try {
      fetchedRole = await service.fetchRole();
    } catch (_) {}
    if (!mounted) {
      return;
    }
    setState(() => role = fetchedRole);
  }

  Future<List<Map<String, dynamic>>> _fetchMenu() {
    return service.fetchMenu(
      filterType: filterType,
      vendorId: widget.vendorId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = service.user?.uid;

    return Scaffold(
      backgroundColor: CateringPalette.canvas,
      appBar: buildCateringAppBar(
        title: widget.title,
        actions: [
          if (role == 'catering')
            IconButton(
              tooltip: 'Add menu item',
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CateringAddMenuScreen(),
                  ),
                );
                if (mounted) {
                  setState(() {});
                }
              },
              icon: const Icon(Icons.add_circle_outline_rounded),
            ),
        ],
      ),
      body: CateringBackground(
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _MenuFilterChip(
                    label: 'All',
                    selected: filterType == 'all',
                    onTap: () => setState(() => filterType = 'all'),
                  ),
                  _MenuFilterChip(
                    label: 'Veg',
                    selected: filterType == 'veg',
                    onTap: () => setState(() => filterType = 'veg'),
                  ),
                  _MenuFilterChip(
                    label: 'Non-Veg',
                    selected: filterType == 'nonveg',
                    onTap: () => setState(() => filterType = 'nonveg'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _fetchMenu(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return CateringEmptyState(
                      title: 'Menu could not be loaded',
                      subtitle: snapshot.error.toString(),
                      icon: Icons.wifi_off_rounded,
                    );
                  }

                  final menu = snapshot.data ?? [];
                  if (menu.isEmpty) {
                    return const CateringEmptyState(
                      title: 'No menu items available',
                      subtitle: 'Try another filter or add your signature dishes to get started.',
                      icon: Icons.ramen_dining_rounded,
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: menu.length,
                    itemBuilder: (context, index) {
                      final item = menu[index];
                      final itemType = (item['type'] ?? '').toString();
                      final isVeg = itemType == 'veg';
                      final isMixed = itemType == 'mixed';
                      final isOwnedByVendor =
                          role == 'catering' && item['vendor_id'] == currentUserId;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        child: CateringSurfaceCard(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 28,
                                backgroundColor: (isVeg
                                        ? CateringPalette.herb
                                        : isMixed
                                            ? CateringPalette.cocoa
                                            : CateringPalette.ember)
                                    .withOpacity(0.12),
                                child: Icon(
                                  isVeg
                                      ? Icons.eco_rounded
                                      : isMixed
                                          ? Icons.restaurant_rounded
                                          : Icons.local_fire_department_rounded,
                                  color: isVeg
                                      ? CateringPalette.herb
                                      : isMixed
                                          ? CateringPalette.cocoa
                                          : CateringPalette.ember,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (item['item_name'] ?? '').toString(),
                                      style: const TextStyle(
                                        color: CateringPalette.ink,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        CateringBadge(
                                          label: itemType.toUpperCase(),
                                          background: (isVeg
                                                  ? const Color(0xFFE7F4EC)
                                                  : isMixed
                                                      ? const Color(0xFFFFE8D6)
                                                  : const Color(0xFFFFE3D9)),
                                          foreground: isVeg
                                              ? CateringPalette.herb
                                              : isMixed
                                                  ? CateringPalette.cocoa
                                              : CateringPalette.ember,
                                        ),
                                        CateringBadge(
                                          label: 'Rs. ${(item['price'] ?? 0).toString()}',
                                          background: CateringPalette.saffron.withOpacity(0.22),
                                          foreground: CateringPalette.cocoa,
                                          icon: Icons.currency_rupee_rounded,
                                        ),
                                        if (item['is_popular'] == true)
                                          const CateringBadge(
                                            label: 'POPULAR',
                                            background: Color(0xFF2B211B),
                                            foreground: Colors.white,
                                            icon: Icons.whatshot_rounded,
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (isOwnedByVendor)
                                IconButton(
                                  onPressed: () async {
                                    await service.deleteMenuItem(item['id'].toString());
                                    if (mounted) {
                                      setState(() {});
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: Colors.redAccent,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MenuFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        labelStyle: TextStyle(
          color: selected ? Colors.white : CateringPalette.muted,
          fontWeight: FontWeight.w700,
        ),
        backgroundColor: Colors.white.withOpacity(0.84),
        selectedColor: CateringPalette.cocoa,
        side: const BorderSide(color: CateringPalette.stroke),
        onSelected: (_) => onTap(),
      ),
    );
  }
}
