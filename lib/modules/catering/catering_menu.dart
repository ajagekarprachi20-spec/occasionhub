import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CateringMenu extends StatefulWidget {
  const CateringMenu({super.key});

  @override
  State<CateringMenu> createState() => _CateringMenuState();
}

class _CateringMenuState extends State<CateringMenu> {
  final _supabase = Supabase.instance.client;
  String _filterType = 'all';

  Future<List<Map<String, dynamic>>> _fetchMenu() async {
    final query = _supabase.from('catering_menu').select();

    if (_filterType != 'all') {
      query.eq('type', _filterType);
    }

    final res = await query.order('price');
    return List<Map<String, dynamic>>.from(res);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catering Menu'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) => setState(() => _filterType = v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'all', child: Text('All')),
              PopupMenuItem(value: 'veg', child: Text('Veg')),
              PopupMenuItem(value: 'nonveg', child: Text('Non-Veg')),
            ],
          )
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _fetchMenu(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                'No menu items available',
                style: TextStyle(fontSize: 16),
              ),
            );
          }

          final menu = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: menu.length,
            itemBuilder: (_, i) {
              final m = menu[i];
              final isVeg = m['type'] == 'veg';

              return Card(
                elevation: 4,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: CircleAvatar(
                    backgroundColor:
                    isVeg ? Colors.green.shade100 : Colors.red.shade100,
                    child: Icon(
                      isVeg ? Icons.eco : Icons.restaurant,
                      color: isVeg ? Colors.green : Colors.red,
                    ),
                  ),
                  title: Text(
                    m['item_name'] ?? '',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('₹ ${m['price']}'),
                  ),
                  trailing: m['is_popular'] == true
                      ? Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'POPULAR',
                      style: TextStyle(
                          color: Colors.white, fontSize: 12),
                    ),
                  )
                      : null,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
